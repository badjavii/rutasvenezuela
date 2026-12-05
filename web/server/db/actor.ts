/**
 * @file actor.ts
 * @brief Contexto transaccional de PostgreSQL por actor; fija rol e identidad en una sola conexión.
 * @security La sesión se recibe de la aplicación; el gestor valida autorización de negocio.
 */
import "server-only";
import type { QueryResult } from "pg";
import { getPool } from "./pool";
import { auditTransaction } from "./audit";
import { parseSession } from "./session";
import type { ActorRole, Session } from "./session";

// Implementa conActor(sesion, operacion) del contrato de seguridad (sección 3): el
// único acceso protegido a datos. Todas las instrucciones van en la misma conexión:
//   BEGIN; SET LOCAL ROLE <rol>; SELECT set_config('app.id_cuenta', $1, true);
//   <operación>; COMMIT
// Ante cualquier error, ROLLBACK antes de devolver la conexión; si el ROLLBACK
// falla, la conexión se descarta.

export interface DatabaseClient {
  query(text: string, values?: unknown[]): Promise<QueryResult>;
  release(destroy?: boolean): void;
}

export interface ClientSource {
  connect(): Promise<DatabaseClient>;
}

export type ActorOperation<Result> = (client: DatabaseClient) => Promise<Result>;

// SET ROLE no admite parámetros: cada instrucción es una constante de esta lista
// blanca, nunca un texto armado con datos de la sesión.
function setRoleStatement(role: ActorRole): string {
  switch (role) {
    case "rol_visitante":
      return "SET LOCAL ROLE rol_visitante";
    case "rol_guia":
      return "SET LOCAL ROLE rol_guia";
    case "rol_comercio":
      return "SET LOCAL ROLE rol_comercio";
    case "rol_ente":
      return "SET LOCAL ROLE rol_ente";
    case "rol_funcionario":
      return "SET LOCAL ROLE rol_funcionario";
    case "rol_administrador":
      return "SET LOCAL ROLE rol_administrador";
  }
}

async function rollbackQuietly(client: DatabaseClient): Promise<boolean> {
  try {
    await client.query("ROLLBACK");
    return true;
  } catch {
    return false;
  }
}

/**
 * Abre una conexión, fija el contexto local, ejecuta la operación y confirma o revierte antes de devolverla.
 * @transaction Una conexión; rollback ante error y descarte si no puede revertirse.
 */
export async function runAsActor<Result>(
  source: ClientSource,
  session: Session,
  operation: ActorOperation<Result>,
): Promise<Result> {
  if (parseSession(session)===null) {
    throw new Error("Sesión inválida: cuenta o rol no válido.");
  }
  const statement = setRoleStatement(session.role);
  const client = await source.connect();
  try {
    await client.query("BEGIN");
    await client.query(statement);
    await client.query("SELECT set_config('app.id_cuenta', $1, true)", [String(session.accountId)]);
    const result = await operation(client);
    await client.query("COMMIT");
    client.release(false);
    return result;
  } catch (error) {
    const rolledBack = await rollbackQuietly(client);
    client.release(!rolledBack);
    throw error;
  }
}

// Punto de entrada para las server actions: selecciona el pool por el rol validado.
/**
 * Ejecuta una operación bajo el contexto transaccional de la sesión recibida.
 * @param session - Contexto de sesión validado por el servidor.
 * @transaction Una conexión; rollback ante error y descarte si no puede revertirse.
 */
export async function withActor<Result>(session: Session, operation: ActorOperation<Result>): Promise<Result> {
  async function execute(observed:ActorOperation<Result>):Promise<Result> {
    if (parseSession(session)===null) throw new Error("Sesión inválida.");
    return runAsActor(getPool(session.role),session,observed);
  }
  return auditTransaction("database",session,execute,operation);
}
