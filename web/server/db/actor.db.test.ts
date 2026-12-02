// runAsActor contra PostgreSQL, conectado como app_rv a una base construida con
// database/build.sql (npm run test:db, variable RV_TEST_DATABASE_URL).
// Casos del contrato de seguridad: SEC-07 (sin cambios parciales), SEC-09 y SEC-12
// (sin contaminación de rol ni de cuenta en la conexión reutilizada), SEC-13 y
// SEC-18 (sin acceso directo a tablas).
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { Pool } from "pg";
import { runAsActor } from "./actor";
import type { DatabaseClient } from "./actor";
import type { Session } from "./session";

interface ConnectionContext {
  role: string;
  account: string | null;
}

const connectionString = process.env.RV_TEST_DATABASE_URL;
// Una sola conexión: cada operación reutiliza la misma, como un pool ocupado.
const pool = new Pool({ connectionString: connectionString, max: 1 });

async function readContext(client: DatabaseClient | Pool): Promise<ConnectionContext> {
  const result = await client.query(
    "SELECT current_user AS role, NULLIF(current_setting('app.id_cuenta', true), '') AS account",
  );
  return { role: result.rows[0].role, account: result.rows[0].account };
}

function requireDatabase(): void {
  if (connectionString === undefined || connectionString === "") {
    throw new Error("Falta RV_TEST_DATABASE_URL: conexión de app_rv a una base construida con database/build.sql");
  }
}

async function closePool(): Promise<void> {
  await pool.end();
}

async function setsTheActorRoleAndAccount(): Promise<void> {
  const session: Session = { accountId: 42, role: "rol_visitante" };
  const context = await runAsActor(pool, session, readContext);
  expect(context).toEqual({ role: "rol_visitante", account: "42" });
}

async function leavesNoContextAfterCommit(): Promise<void> {
  const guide: Session = { accountId: 7, role: "rol_guia" };
  const visitor: Session = { accountId: 8, role: "rol_visitante" };

  expect(await runAsActor(pool, guide, readContext)).toEqual({ role: "rol_guia", account: "7" });
  expect(await readContext(pool)).toEqual({ role: "app_rv", account: null });
  expect(await runAsActor(pool, visitor, readContext)).toEqual({ role: "rol_visitante", account: "8" });
  expect(await readContext(pool)).toEqual({ role: "app_rv", account: null });
}

async function undoesEverythingWhenTheOperationFails(): Promise<void> {
  const session: Session = { accountId: 42, role: "rol_visitante" };
  const failure = new Error("fallo provocado después de escribir");

  async function writeThenFail(client: DatabaseClient): Promise<void> {
    await client.query("CREATE TEMPORARY TABLE prueba_sin_cambios (valor integer)");
    await client.query("INSERT INTO prueba_sin_cambios VALUES (1)");
    throw failure;
  }

  await expect(runAsActor(pool, session, writeThenFail)).rejects.toBe(failure);
  const leftover = await pool.query("SELECT to_regclass('pg_temp.prueba_sin_cambios') AS tabla");
  expect(leftover.rows[0].tabla).toBeNull();
  expect(await readContext(pool)).toEqual({ role: "app_rv", account: null });
}

async function deniesDirectTableAccessToTheActor(): Promise<void> {
  const session: Session = { accountId: 42, role: "rol_administrador" };

  async function readTableDirectly(client: DatabaseClient): Promise<void> {
    await client.query("SELECT count(*) FROM rutasvzla.estado");
  }

  await expect(runAsActor(pool, session, readTableDirectly)).rejects.toMatchObject({ code: "42501" });
  expect(await readContext(pool)).toEqual({ role: "app_rv", account: null });
}

async function deniesDirectTableAccessToAppRv(): Promise<void> {
  await expect(pool.query("SELECT count(*) FROM rutasvzla.estado")).rejects.toMatchObject({ code: "42501" });
}

function describeRunAsActorOnPostgres(): void {
  beforeAll(requireDatabase);
  afterAll(closePool);
  it("fija el rol del actor y su cuenta dentro de la transacción", setsTheActorRoleAndAccount);
  it("no deja rol ni cuenta en la conexión reutilizada (SEC-09, SEC-12)", leavesNoContextAfterCommit);
  it("no deja cambios parciales si la operación falla (SEC-07)", undoesEverythingWhenTheOperationFails);
  it("el actor no lee tablas directamente (SEC-13)", deniesDirectTableAccessToTheActor);
  it("app_rv sin rol de actor no lee tablas (SEC-18)", deniesDirectTableAccessToAppRv);
}

describe("runAsActor en PostgreSQL", describeRunAsActorOnPostgres);
