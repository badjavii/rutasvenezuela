/**
 * @file authentication.test.ts
 * @author Sebastián Armas
 * @brief Flujo de autenticación con rol_autenticacion, separado de runAsActor.
 */
import { expect, it } from "vitest";
import type { QueryResult } from "pg";
import type { ClientSource, DatabaseClient } from "./actor";
import { checkSession, closeSession, openSession } from "./authentication";

interface Fake { source: ClientSource; statements: string[]; released: boolean[] }

function fake(rows: Record<string, unknown>[], failure: Error | null): Fake {
  const statements: string[] = [];
  const released: boolean[] = [];
  async function query(statement: string): Promise<QueryResult> {
    statements.push(statement);
    if (failure !== null && statement.includes("rutasvzla.")) {
      throw failure;
    }
    return { command: "SELECT", rowCount: rows.length, oid: 0, fields: [], rows: rows };
  }
  function release(destroy?: boolean): void {
    released.push(destroy === true);
  }
  async function connect(): Promise<DatabaseClient> {
    return { query: query, release: release };
  }
  return { source: { connect: connect }, statements: statements, released: released };
}

function invalidPassword(): Error {
  return Object.assign(new Error("El identificador o la contraseña no coinciden."), { code: "28P01" });
}

async function opens(): Promise<void> {
  const db = fake([{ id_sesion: "0b6f5d2e-8f43-4c1a-9e57-3c1f1d2a7b10", id_cuenta: 7, rol: "rol_visitante", expira: new Date(1800000) }], null);
  expect(await openSession(db.source, "visitante", "V-1", "clave")).toEqual({
    sessionId: "0b6f5d2e-8f43-4c1a-9e57-3c1f1d2a7b10", accountId: 7, role: "rol_visitante", expiresAt: new Date(1800000),
  });
  expect(db.statements).toEqual([
    "BEGIN",
    "SET LOCAL ROLE rol_autenticacion",
    "SELECT set_config('app.id_cuenta', '', true)",
    "SELECT id_sesion, id_cuenta, rol, expira FROM rutasvzla.fn_iniciar_sesion($1, $2, $3, $4)",
    "COMMIT",
  ]);
  expect(db.released).toEqual([false]);
}
it("inicia sesión solo con rol_autenticacion", opens);

async function rejects(): Promise<void> {
  const db = fake([], invalidPassword());
  expect(await openSession(db.source, "visitante", "V-1", "mala")).toBeNull();
  expect(db.statements[db.statements.length - 1]).toBe("ROLLBACK");
  expect(db.released).toEqual([false]);
}
it("convierte el rechazo del gestor en null, sin detalles", rejects);

async function otherErrors(): Promise<void> {
  const db = fake([], new Error("conexión perdida"));
  await expect(openSession(db.source, "visitante", "V-1", "clave")).rejects.toThrow("conexión perdida");
}
it("no oculta errores que no son de credenciales", otherErrors);

async function checks(): Promise<void> {
  const valid = fake([{ id_cuenta: 7, rol: "rol_guia", expira: new Date(1800000) }], null);
  expect(await checkSession(valid.source, "0b6f5d2e-8f43-4c1a-9e57-3c1f1d2a7b10")).toEqual({ accountId: 7, role: "rol_guia" });
  expect(valid.statements[3]).toBe("SELECT id_cuenta, rol, expira FROM rutasvzla.fn_validar_sesion($1)");
  const revoked = fake([], null);
  expect(await checkSession(revoked.source, "0b6f5d2e-8f43-4c1a-9e57-3c1f1d2a7b10")).toBeNull();
  const strange = fake([{ id_cuenta: 7, rol: "rol_autenticacion", expira: new Date(1800000) }], null);
  expect(await checkSession(strange.source, "0b6f5d2e-8f43-4c1a-9e57-3c1f1d2a7b10")).toBeNull();
}
it("valida la sesión en el gestor y rechaza roles fuera de la lista", checks);

async function closes(): Promise<void> {
  const db = fake([], null);
  await closeSession(db.source, "0b6f5d2e-8f43-4c1a-9e57-3c1f1d2a7b10");
  expect(db.statements).toEqual(["BEGIN", "SET LOCAL ROLE rol_autenticacion", "SELECT set_config('app.id_cuenta', '', true)", "CALL rutasvzla.sp_cerrar_sesion($1)", "COMMIT"]);
}
it("cierra solo la sesión indicada", closes);
