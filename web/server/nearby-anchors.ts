/**
 * @file nearby-anchors.ts
 * @author Javier Otero
 * @brief Servicio de aplicación de HU-02 para conectar la consulta protegida con V05.
 * @security Recibe exclusivamente una sesión previamente validada por el servidor.
 * No es una Server Action expuesta al navegador.
 */
import "server-only";
import type { Session } from "./db/session";
import { nearbyResources } from "./repositories/spatial";
import type { VisitorPosition } from "./repositories/spatial";
import { toArAnchor } from "@/lib/ar-anchor";
import type { ArAnchor } from "@/lib/ar-anchor";

/**
 * Recupera la respuesta de proximidad y la adapta a la presentación.
 * @param session - Sesión autenticada proporcionada por el servidor.
 * @param position - Coordenadas y elevación en la referencia del modelo.
 * @returns Anclajes cercanos tipados; [] representa ausencia de resultados.
 * @see fn_recursos_3d_cercanos
 */
export async function loadNearbyAnchors(session: Session, position: VisitorPosition): Promise<ArAnchor[]> {
  const rows = await nearbyResources(session,position);
  return rows.map(toArAnchor);
}
