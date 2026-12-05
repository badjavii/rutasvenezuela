/**
 * @file authenticated-view.ts
 * @author Javier Otero
 * @brief Control de acceso a las páginas funcionales del servidor.
 */
import "server-only";
import { connection } from "next/server";
import { redirect } from "next/navigation";
import { getVerifiedSession } from "./db/verified-session";
import type { ActorRole,Session } from "./db/session";

/** @brief Obtiene identidad por solicitud antes de cargar datos privados. */
export async function requireViewSession(roles:readonly ActorRole[]):Promise<Session> {
  await connection();
  const session=await getVerifiedSession();
  // Sin sesión se pide entrar; con otro rol, la vista no le corresponde.
  if (session===null) redirect("/entrar");
  if (!roles.includes(session.role)) redirect("/sin-permiso");
  return session;
}
