/**
 * @file verified-session.ts
 * @author Javier Otero
 * @brief Punto de conexión con el proveedor de sesión del equipo.
 * @security Falla cerrado. No hay cookie, variable de entorno, formulario
 * ni cuenta de prueba que permita saltar la autenticación.
 */
import "server-only";
import type { Session } from "./session";

/**
 * Devuelve la sesión validada de la solicitud actual.
 * @returns null mientras no se integre el proveedor que verifica firma,
 * expiración, revocación por dispositivo y asociación de actor.
 * @note Valeria/Sebastián deben conectar su implementación aquí; no emitir
 * tokens ni inventar formato de cookie en los módulos funcionales.
 */
export async function getVerifiedSession(): Promise<Session | null> {
  return null;
}
