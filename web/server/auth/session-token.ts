/**
 * @file session-token.ts
 * @author Sebastián Armas
 * @brief Cookie de sesión firmada con HMAC-SHA256 (HU-08, acuerdos del 02/12/2026).
 * @security La firma impide cambiar la cuenta, el rol o el vencimiento; no cifra el
 * contenido. La revocación la decide el gestor con fn_validar_sesion.
 */
import "server-only";
import { createHmac, timingSafeEqual } from "node:crypto";
import { isValidAccountId, parseSession } from "../db/session";
import type { ActorRole } from "../db/session";

export const SESSION_COOKIE = "rv_sesion";

// 30 minutos desde la autenticación, sin renovación (acuerdo 2 del 02/12/2026).
export const SESSION_SECONDS = 1800;

const MIN_SECRET_LENGTH = 32;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;

export interface SessionClaims {
  sid: string;
  accountId: number;
  role: ActorRole;
  iat: number;
  exp: number;
}

function checkSecret(secret: string): void {
  if (secret.length < MIN_SECRET_LENGTH) {
    throw new Error("RV_SESSION_SECRET debe tener al menos 32 caracteres.");
  }
}

function signature(payload: string, secret: string): Buffer {
  return createHmac("sha256", secret).update(payload).digest();
}

/**
 * Lee la clave de firma del entorno del servidor.
 * @returns La clave, o null si falta o es corta: entonces nadie tiene sesión.
 */
export function sessionSecret(): string | null {
  const secret = process.env.RV_SESSION_SECRET;
  if (secret === undefined || secret.length < MIN_SECRET_LENGTH) {
    return null;
  }
  return secret;
}

/**
 * Firma los datos de una sesión recién abierta por el gestor.
 */
export function signSessionToken(claims: SessionClaims, secret: string): string {
  checkSecret(secret);
  const payload = Buffer.from(JSON.stringify(claims)).toString("base64url");
  return payload + "." + signature(payload, secret).toString("base64url");
}

function toClaims(value: unknown): SessionClaims | null {
  if (typeof value !== "object" || value === null) {
    return null;
  }
  const session = parseSession(value);
  if (session === null || !("sid" in value) || !("iat" in value) || !("exp" in value)) {
    return null;
  }
  const { sid, iat, exp } = value;
  if (typeof sid !== "string" || !UUID.test(sid) || !isValidAccountId(session.accountId)) {
    return null;
  }
  if (typeof iat !== "number" || typeof exp !== "number" || !Number.isInteger(iat) || !Number.isInteger(exp) || exp <= iat) {
    return null;
  }
  return { sid: sid, accountId: session.accountId, role: session.role, iat: iat, exp: exp };
}

/**
 * Verifica la firma, la forma y el vencimiento de la cookie.
 * @param nowSeconds - Hora actual en segundos desde 1970.
 * @returns Los datos firmados, o null si algo no cuadra.
 */
export function readSessionToken(token: string, secret: string, nowSeconds: number): SessionClaims | null {
  const parts = token.split(".");
  if (parts.length !== 2 || parts[0] === "" || parts[1] === "") {
    return null;
  }
  const expected = signature(parts[0], secret);
  const received = Buffer.from(parts[1], "base64url");
  if (received.length !== expected.length || !timingSafeEqual(received, expected)) {
    return null;
  }
  let value: unknown;
  try {
    value = JSON.parse(Buffer.from(parts[0], "base64url").toString("utf8"));
  } catch {
    return null;
  }
  const claims = toClaims(value);
  if (claims === null || nowSeconds >= claims.exp) {
    return null;
  }
  return claims;
}
