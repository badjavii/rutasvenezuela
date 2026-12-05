/**
 * @file verified-session.ts
 * @author Javier Otero, Sebastián Armas
 * @brief Sesión verificada de la solicitud actual (HU-08).
 * @security Falla cerrado. Primero se verifica la firma y el vencimiento de la
 * cookie, sin tocar el gestor; después el gestor confirma que la sesión no se cerró
 * y que la cuenta sigue siendo del actor. No hay cuenta de prueba ni atajo.
 */
import "server-only";
import { cookies } from "next/headers";
import { readSessionToken, sessionSecret, SESSION_COOKIE } from "../auth/session-token";
import { authenticationSource, checkSession } from "./authentication";
import type { Session } from "./session";

/**
 * Devuelve la sesión validada de la solicitud actual.
 * @returns null si no hay cookie, si es inválida o vencida, si falta la clave de
 * firma, o si el gestor ya no reconoce la sesión.
 */
export async function getVerifiedSession(): Promise<Session | null> {
  const secret = sessionSecret();
  if (secret === null) {
    return null;
  }
  const token = (await cookies()).get(SESSION_COOKIE)?.value;
  if (token === undefined) {
    return null;
  }
  const claims = readSessionToken(token, secret, Math.floor(Date.now() / 1000));
  if (claims === null) {
    return null;
  }
  const confirmed = await checkSession(authenticationSource(), claims.sid);
  if (confirmed === null || confirmed.accountId !== claims.accountId || confirmed.role !== claims.role) {
    return null;
  }
  return { accountId: claims.accountId, role: claims.role };
}
