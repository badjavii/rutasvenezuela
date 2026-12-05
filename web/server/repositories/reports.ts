/**
 * @file reports.ts
 * @author Javier Otero
 * @brief Consultas de conservación (RP-1) y seguridad de rutas (VA-4).
 * @security Requiere una sesión validada por la capa de aplicación;
 * la identidad y autorización de negocio se comprueban en PostgreSQL.
 */
import "server-only";
import type { Session } from "../db/session";
import type { RouteKey } from "@/lib/route-links";
import { readObject, readObjects } from "./routine-result";
import type { RoutineObject } from "./routine-result";

/**
 * Recupera el reporte de conservación.
 * @param session - Sesión institucional validada.
 * @param state - Filtro territorial opcional.
 * @param municipality - Filtro municipal opcional.
 * @returns Indicadores calculados por el gestor.
 * @security No se amplía la competencia institucional mediante los filtros.
 * @see fn_reporte_conservacion
 */
export async function conservationReport(session: Session,state: string | null,municipality: string | null): Promise<RoutineObject> {
  return readObject(session,"SELECT rutasvzla.fn_reporte_conservacion($1, $2) AS result",[state,municipality]);
}

/**
 * Recupera el semáforo de seguridad y el detalle de incidencias.
 * @param session - Sesión de visitante validada.
 * @param route - Clave compuesta de la ruta.
 * @returns Nivel, promedio, cantidad de valoraciones e incidencias.
 * @note No calcula el nivel en TypeScript; respeta el resultado de PostgreSQL.
 * @see fn_seguridad_ruta
 */
export async function routeSafety(session: Session,route: RouteKey): Promise<RoutineObject> {
  return readObject(session,"SELECT rutasvzla.fn_seguridad_ruta($1, $2, $3) AS result",[route.state,route.municipality,route.name]);
}

/** @brief Recupera los filtros de competencia del ente autenticado. */
export async function conservationScope(session:Session):Promise<RoutineObject[]> {
  return readObjects(session,"SELECT rutasvzla.fn_consultar_territorio_conservacion() AS result",[]);
}
