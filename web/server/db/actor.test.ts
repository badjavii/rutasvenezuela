// Secuencia de la transacción de runAsActor con una conexión simulada (contrato de
// seguridad, sección 3). Caso SEC-20: si el ROLLBACK falla, la conexión se descarta.
import { describe, expect, it } from "vitest";
import type { QueryResult } from "pg";
import { runAsActor } from "./actor";
import type { ClientSource, DatabaseClient } from "./actor";
import type { Session } from "./session";

interface RecordedQuery {
  text: string;
  values: unknown[] | undefined;
}

interface FakeDatabase {
  source: ClientSource;
  queries: RecordedQuery[];
  releases: (boolean | undefined)[];
  connections: number;
}

function emptyResult(): QueryResult {
  return { command: "", rowCount: 0, oid: 0, fields: [], rows: [] };
}

function createFakeDatabase(failingStatement: string | null): FakeDatabase {
  const database: FakeDatabase = {
    source: { connect: connect },
    queries: [],
    releases: [],
    connections: 0,
  };

  async function query(text: string, values?: unknown[]): Promise<QueryResult> {
    database.queries.push({ text: text, values: values });
    if (text === failingStatement) {
      throw new Error("fallo simulado en " + text);
    }
    return emptyResult();
  }

  function release(destroy?: boolean): void {
    database.releases.push(destroy);
  }

  async function connect(): Promise<DatabaseClient> {
    database.connections = database.connections + 1;
    return { query: query, release: release };
  }

  return database;
}

const visitor: Session = { accountId: 42, role: "rol_visitante" };

function statementsOf(database: FakeDatabase): string[] {
  const statements: string[] = [];
  for (const recorded of database.queries) {
    statements.push(recorded.text);
  }
  return statements;
}

async function runsTheOperationInsideTheActorTransaction(): Promise<void> {
  const database = createFakeDatabase(null);

  async function operation(client: DatabaseClient): Promise<string> {
    await client.query("SELECT 1");
    return "resultado";
  }

  const result = await runAsActor(database.source, visitor, operation);

  expect(result).toBe("resultado");
  expect(statementsOf(database)).toEqual([
    "BEGIN",
    "SET LOCAL ROLE rol_visitante",
    "SELECT set_config('app.id_cuenta', $1, true)",
    "SELECT 1",
    "COMMIT",
  ]);
  expect(database.queries[2].values).toEqual(["42"]);
  expect(database.releases).toEqual([false]);
}

async function rollsBackAndRethrowsWhenTheOperationFails(): Promise<void> {
  const database = createFakeDatabase(null);
  const failure = new Error("error del gestor");

  async function operation(): Promise<string> {
    throw failure;
  }

  await expect(runAsActor(database.source, visitor, operation)).rejects.toBe(failure);
  expect(statementsOf(database)).toEqual([
    "BEGIN",
    "SET LOCAL ROLE rol_visitante",
    "SELECT set_config('app.id_cuenta', $1, true)",
    "ROLLBACK",
  ]);
  expect(database.releases).toEqual([false]);
}

async function discardsTheConnectionWhenRollbackFails(): Promise<void> {
  const database = createFakeDatabase("ROLLBACK");
  const failure = new Error("error del gestor");

  async function operation(): Promise<string> {
    throw failure;
  }

  await expect(runAsActor(database.source, visitor, operation)).rejects.toBe(failure);
  expect(database.releases).toEqual([true]);
}

async function rollsBackWhenCommitFails(): Promise<void> {
  const database = createFakeDatabase("COMMIT");

  async function operation(): Promise<string> {
    return "resultado";
  }

  await expect(runAsActor(database.source, visitor, operation)).rejects.toThrow("COMMIT");
  expect(statementsOf(database).slice(-2)).toEqual(["COMMIT", "ROLLBACK"]);
  expect(database.releases).toEqual([false]);
}

async function rejectsAnInvalidSessionBeforeConnecting(): Promise<void> {
  const database = createFakeDatabase(null);
  const invalid: Session = { accountId: 0, role: "rol_visitante" };

  async function operation(): Promise<string> {
    return "resultado";
  }

  await expect(runAsActor(database.source, invalid, operation)).rejects.toThrow();
  expect(database.connections).toBe(0);
}

function describeRunAsActor(): void {
  it("ejecuta la operación con el rol y la cuenta en la misma transacción", runsTheOperationInsideTheActorTransaction);
  it("revierte y propaga el error si la operación falla", rollsBackAndRethrowsWhenTheOperationFails);
  it("descarta la conexión si el ROLLBACK falla (SEC-20)", discardsTheConnectionWhenRollbackFails);
  it("revierte si el COMMIT falla", rollsBackWhenCommitFails);
  it("rechaza una sesión inválida sin pedir una conexión", rejectsAnInvalidSessionBeforeConnecting);
}

describe("runAsActor", describeRunAsActor);
