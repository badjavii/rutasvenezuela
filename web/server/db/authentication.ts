/**
 * @file authentication.ts
 * @author Sebastián Armas
 * @brief Flujo de autenticación con rol_autenticacion, separado de runAsActor.
 * @security Antes de que exista una sesión no se asume ningún rol de actor. La
 * aplicación no ve el hash ni sabe por qué falló un inicio de sesión.
 */
import "server-only";
import type { ClientSource, DatabaseClient } from "./actor";
import { getAuthenticationPool } from "./pool";
import { auditTransaction } from "./audit";
import { parseSession } from "./session";
import type { ActorRole } from "./session";

export interface OpenedSession {
  sessionId: string;
  accountId: number;
  role: ActorRole;
  expiresAt: Date;
}

type AuthenticationOperation<Result> = (client: DatabaseClient) => Promise<Result>;

async function rollbackQuietly(client: DatabaseClient): Promise<boolean> {
  try {
    await client.query("ROLLBACK");
    return true;
  } catch {
    return false;
  }
}

/**
 * Ejecuta una operación de autenticación en una transacción con rol_autenticacion.
 * @transaction Una conexión; rollback ante error y descarte si no puede revertirse.
 */
async function runAuthenticationTransaction<Result>(source: ClientSource, operation: AuthenticationOperation<Result>): Promise<Result> {
  const client = await source.connect();
  try {
    await client.query("BEGIN");
    await client.query("SET LOCAL ROLE rol_autenticacion");
    await client.query("SELECT set_config('app.id_cuenta', '', true)");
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

/** Ejecuta la operación y registra el resultado sin credenciales ni identificadores de sesión. */
export async function runAsAuthentication<Result>(source: ClientSource, operation: AuthenticationOperation<Result>): Promise<Result> {
  async function execute(observed: AuthenticationOperation<Result>): Promise<Result> {
    return runAuthenticationTransaction(source, observed);
  }
  return auditTransaction("authentication", null, execute, operation);
}

/** Entrada del pool de autenticación para operaciones del servidor. */
export async function withAuthentication<Result>(operation: AuthenticationOperation<Result>): Promise<Result> {
  return runAsAuthentication(authenticationSource(), operation);
}

function isInvalidCredentials(error: unknown): boolean {
  return error instanceof Error && "code" in error && error.code === "28P01";
}

/**
 * Verifica las credenciales en el gestor y abre una sesión.
 * @param license Código de licencia que completa la clave del guía.
 * @returns La sesión abierta, o null si los datos de acceso no coinciden.
 * @see fn_iniciar_sesion
 */
export async function openSession(source: ClientSource, type: string, identifier: string, password: string, license: string | null = null): Promise<OpenedSession | null> {
  async function operation(client: DatabaseClient): Promise<OpenedSession> {
    const result = await client.query("SELECT id_sesion, id_cuenta, rol, expira FROM rutasvzla.fn_iniciar_sesion($1, $2, $3, $4)", [type, identifier, password, license]);
    const row = result.rows[0];
    const session = parseSession({ accountId: row?.id_cuenta, role: row?.rol });
    if (result.rows.length !== 1 || session === null || typeof row.id_sesion !== "string" || !(row.expira instanceof Date)) {
      throw new Error("Respuesta inesperada del gestor al iniciar sesión.");
    }
    return { sessionId: row.id_sesion, accountId: session.accountId, role: session.role, expiresAt: row.expira };
  }
  try {
    return await runAsAuthentication(source, operation);
  } catch (error) {
    if (isInvalidCredentials(error)) {
      return null;
    }
    throw error;
  }
}

/**
 * Confirma en el gestor que la sesión sigue abierta, vigente y asociada a su actor.
 * @returns Cuenta y rol de la sesión, o null si ya no vale.
 * @see fn_validar_sesion
 */
export async function checkSession(source: ClientSource, sessionId: string): Promise<{ accountId: number; role: ActorRole } | null> {
  async function operation(client: DatabaseClient): Promise<{ accountId: number; role: ActorRole } | null> {
    const result = await client.query("SELECT id_cuenta, rol, expira FROM rutasvzla.fn_validar_sesion($1)", [sessionId]);
    if (result.rows.length !== 1) {
      return null;
    }
    return parseSession({ accountId: result.rows[0].id_cuenta, role: result.rows[0].rol });
  }
  return runAsAuthentication(source, operation);
}

/**
 * Cierra solo la sesión indicada (cierre por dispositivo).
 * @see sp_cerrar_sesion
 */
export async function closeSession(source: ClientSource, sessionId: string): Promise<void> {
  async function operation(client: DatabaseClient): Promise<void> {
    await client.query("CALL rutasvzla.sp_cerrar_sesion($1)", [sessionId]);
  }
  await runAsAuthentication(source, operation);
}

/** @brief Fuente de conexiones de la aplicación para el flujo de autenticación. */
export function authenticationSource(): ClientSource {
  return getAuthenticationPool();
}
