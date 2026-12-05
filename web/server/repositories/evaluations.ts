/**
 * @file evaluations.ts
 * @author Javier Otero
 * @brief Publicación de evaluaciones respaldadas por recorridos propios (HU-22).
 * @security Requiere una sesión validada por la capa de aplicación;
 * la identidad y autorización de negocio se comprueban en PostgreSQL.
 */
import "server-only";
import type { Session } from "../db/session";
import type { HitoKey } from "./events";
import type { RouteKey } from "@/lib/route-links";
import { landmarkValues } from "./heritage";
import { procedureOutput, stringOutput, readObjects } from "./routine-result";
import type { RoutineObject } from "./routine-result";

export interface ReviewDraft { experience: number; safety: number; opinion: string; }

/**
 * Publica una evaluación de ruta.
 * @param session - Sesión de visitante validada.
 * @param tripId - Recorrido que respalda la reseña.
 * @param route - Clave de la ruta.
 * @param draft - Calificaciones y opinión.
 * @returns Código generado de la evaluación.
 * @security El gestor comprueba pertenencia del recorrido y duplicados.
 * @see sp_publicar_evaluacion_ruta
 */
export async function publishRouteReview(session: Session,tripId: number,route: RouteKey,draft: ReviewDraft): Promise<string> {
  const result = await procedureOutput(session,"CALL rutasvzla.sp_publicar_evaluacion_ruta($1, $2, $3, $4, $5, $6, $7, NULL)",[tripId,route.state,route.municipality,route.name,draft.experience,draft.safety,draft.opinion],"p_codigo");
  return stringOutput(result);
}

/**
 * Publica una evaluación de un hito del recorrido.
 * @param key - Clave del hito evaluado.
 * @returns Código generado por PostgreSQL.
 * @see sp_publicar_evaluacion_hito
 */
export async function publishLandmarkReview(session: Session,tripId: number,key: HitoKey,draft: ReviewDraft): Promise<string> {
  const result = await procedureOutput(session,"CALL rutasvzla.sp_publicar_evaluacion_hito($1, $2, $3, $4, $5, $6, $7, $8, NULL)",[tripId,...landmarkValues(key),draft.experience,draft.safety,draft.opinion],"p_codigo");
  return stringOutput(result);
}

/**
 * Recupera los objetivos de evaluación de los recorridos propios.
 * @param session - Sesión autenticada del visitante.
 * @returns Recorridos y objetivos con elegibilidad y código previo.
 * @see fn_consultar_objetivos_evaluacion
 * @security El gestor filtra por identidad; no recibe un identificador de visitante.
 */
export async function listReviewTargets(session: Session): Promise<RoutineObject[]> {
  return readObjects(session,"SELECT rutasvzla.fn_consultar_objetivos_evaluacion() AS result",[]);
}
