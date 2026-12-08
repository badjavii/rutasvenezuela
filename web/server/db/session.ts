/**
 * @file session.ts
 * @brief Contrato de identidad y rol de sesión utilizado por la capa de datos.
 */
import "server-only";

// Roles de actor que la aplicación puede asumir con SET LOCAL ROLE (contrato de
// seguridad, sección 3). rol_autenticacion queda fuera: se usa solo en el flujo de
// inicio de sesión, separado de runAsActor.
export type ActorRole =
  | "rol_visitante"
  | "rol_guia"
  | "rol_comercio"
  | "rol_ente"
  | "rol_funcionario"
  | "rol_administrador";

export interface Session {
  accountId: number;
  role: ActorRole;
}

const ACTOR_ROLES: readonly ActorRole[] = [
  "rol_visitante",
  "rol_guia",
  "rol_comercio",
  "rol_ente",
  "rol_funcionario",
  "rol_administrador",
];

// id_cuenta es INTEGER en PostgreSQL.
const MAX_ACCOUNT_ID = 2147483647;

/**
 * Comprueba el formato del identificador lógico de cuenta.
 */
export function isValidAccountId(value: unknown): value is number {
  if (typeof value !== "number" || !Number.isInteger(value)) {
    return false;
  }
  return value >= 1 && value <= MAX_ACCOUNT_ID;
}

function toActorRole(value: unknown): ActorRole | null {
  for (const role of ACTOR_ROLES) {
    if (value === role) {
      return role;
    }
  }
  return null;
}

// Valida un valor externo (por ejemplo, el contenido de la cookie ya verificada) y
// devuelve la sesión, o null si no tiene la forma esperada.
export function parseSession(value: unknown): Session | null {
  if (typeof value !== "object" || value === null) {
    return null;
  }
  if (!("accountId" in value) || !("role" in value)) {
    return null;
  }
  if (!isValidAccountId(value.accountId)) {
    return null;
  }
  const role = toActorRole(value.role);
  if (role === null) {
    return null;
  }
  return { accountId: value.accountId, role: role };
}
