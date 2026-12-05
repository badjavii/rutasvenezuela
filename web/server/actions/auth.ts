"use server";
/**
 * @file auth.ts
 * @author Sebastián Armas
 * @brief Acciones de entrar y salir (V01, HU-08).
 * @security El navegador no elige el rol: lo deriva el gestor de la cuenta. La
 * contraseña no se devuelve ni se registra; los rechazos son todos iguales.
 */
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { navigationFor } from "@/components/layout/navigation";
import { identifierType } from "@/lib/sign-in";
import type { SignInState } from "@/lib/sign-in";
import { signInLimiter } from "../auth/attempt-limiter";
import { readSessionToken, sessionSecret, signSessionToken, SESSION_COOKIE, SESSION_SECONDS } from "../auth/session-token";
import { authenticationSource, closeSession, openSession } from "../db/authentication";
import type { ActorRole } from "../db/session";

const REJECTED = "Los datos de acceso no coinciden. Revísalos e inténtalo de nuevo.";
const LIMITED = "Demasiados intentos con este identificador. Espera unos minutos e inténtalo de nuevo.";
const UNAVAILABLE = "No se pudo iniciar sesión en este momento. Inténtalo de nuevo más tarde.";

function homeFor(role: ActorRole): string {
  return navigationFor(role).groups[0].links[0].href;
}

function text(data: FormData, name: string, max: number): string | null {
  const value = data.get(name);
  if (typeof value !== "string" || value.length > max) {
    return null;
  }
  return value;
}

/**
 * Verifica las credenciales en el gestor y guarda la cookie firmada de la sesión.
 * @returns El estado del formulario si se rechaza; si entra, redirige al inicio del rol.
 */
export async function signIn(previous: SignInState, data: FormData): Promise<SignInState> {
  const typeValue = text(data, "tipo", 20) ?? "";
  const identifier = (text(data, "identificador", 30) ?? "").trim();
  const password = text(data, "contrasena", 200) ?? "";
  const type = identifierType(typeValue);
  let license: string | null = null;
  if (type?.value === "guia") {
    license = text(data, "licencia", 30)?.trim() ?? "";
    if (!license) return { error: REJECTED, type: type.value, identifier };
  }
  if (type === null || identifier === "" || password === "") {
    return { error: REJECTED, type: previous.type, identifier: identifier };
  }
  const secret = sessionSecret();
  if (secret === null) {
    return { error: UNAVAILABLE, type: type.value, identifier: identifier };
  }
  const key = type.value + ":" + identifier;
  if (signInLimiter.isBlocked(key, Date.now())) {
    return { error: LIMITED, type: type.value, identifier: identifier };
  }
  let opened = null;
  try {
    opened = await openSession(authenticationSource(), type.value, identifier, password, license);
  } catch {
    // El detalle queda en el servidor; el formulario solo dice que no se pudo.
    return { error: UNAVAILABLE, type: type.value, identifier: identifier };
  }
  if (opened === null) {
    signInLimiter.recordFailure(key, Date.now());
    return { error: REJECTED, type: type.value, identifier: identifier };
  }
  signInLimiter.reset(key);
  const issuedAt = Math.floor(Date.now() / 1000);
  const expiresAt = Math.min(issuedAt + SESSION_SECONDS, Math.floor(opened.expiresAt.getTime() / 1000));
  const token = signSessionToken({ sid: opened.sessionId, accountId: opened.accountId, role: opened.role, iat: issuedAt, exp: expiresAt }, secret);
  (await cookies()).set(SESSION_COOKIE, token, {
    httpOnly: true,
    secure: process.env.NODE_ENV === "production",
    sameSite: "lax",
    path: "/",
    maxAge: SESSION_SECONDS,
  });
  redirect(homeFor(opened.role));
}

/**
 * Cierra la sesión de este dispositivo: la revoca en el gestor y borra la cookie.
 * Las sesiones de la misma cuenta en otros dispositivos siguen abiertas.
 */
export async function signOut(): Promise<void> {
  const jar = await cookies();
  const token = jar.get(SESSION_COOKIE)?.value;
  const secret = sessionSecret();
  if (token !== undefined && secret !== null) {
    // Se acepta aunque haya vencido: cerrar una sesión vencida no hace daño.
    const claims = readSessionToken(token, secret, 0);
    if (claims !== null) {
      await closeSession(authenticationSource(), claims.sid);
    }
  }
  jar.delete(SESSION_COOKIE);
  redirect("/entrar");
}
