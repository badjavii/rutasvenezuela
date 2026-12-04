import "server-only";
import { withActor } from "../db/actor";
import type { DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";

// Los textos SQL son constantes internas de los repositorios, nunca entradas web.
// La sesión debe provenir del servidor tras autenticación y revocación verificadas.
export async function callProcedure(session: Session, statement: string, values: unknown[]): Promise<void> {
  async function operation(client: DatabaseClient): Promise<void> {
    await client.query(statement, values);
  }
  await withActor(session, operation);
}

export async function readFunction(session: Session, statement: string, values: unknown[]): Promise<Record<string, unknown>[]> {
  async function operation(client: DatabaseClient): Promise<Record<string, unknown>[]> {
    const result = await client.query(statement, values);
    return result.rows;
  }
  return withActor(session, operation);
}

export function textField(row: Record<string, unknown>, column: string): string {
  const value = row[column];
  if (typeof value !== "string") {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return value;
}
