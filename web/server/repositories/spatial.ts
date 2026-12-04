/**
 * @file spatial.ts
 * @author Javier Otero
 * @brief Repositorio de recursos 3D y anclajes administrativos y cercanos (HU-02, HU-13 y HU-14).
 * @security Requiere una sesión validada por la capa de aplicación;
 * la identidad y autorización de negocio se comprueban en PostgreSQL.
 */
import "server-only";
import type { Session } from "../db/session";
import type { HitoKey } from "./events";
import { callProcedure, readFunction } from "./routine";
import { readObjects } from "./routine-result";
import type { RoutineObject } from "./routine-result";
import { landmarkValues } from "./heritage";

export interface ResourceDraft {
  id: number;
  format: string;
  version: string;
  sizeMb: number;
  storagePath: string;
  description: string;
}
export interface PointKey { latitude: number; longitude: number; altitude: number; }
export interface PointDraft extends PointKey {
  azimuth: number;
  inclination: number;
  rotation: number;
  activationRadius: number;
  scale: number;
}
export interface AnchorDraft { point: PointDraft; resourceId: number; links: string[]; }

/** @brief Ordena los metadatos conforme a las firmas SQL de recursos. */
function resourceValues(draft: ResourceDraft): unknown[] {
  return [draft.id, draft.format, draft.version, draft.sizeMb, draft.storagePath, draft.description];
}

/** @brief Conserva las tres coordenadas de la clave del punto. */
function pointValues(point: PointKey): number[] {
  return [point.latitude, point.longitude, point.altitude];
}

/**
 * Convierte los parámetros del punto a los nombres del modelo.
 * @note La altitud se mide respecto al suelo; no equivale a la elevación.
 */
function pointJson(point: PointDraft): string {
  return JSON.stringify({latitud:point.latitude,longitud:point.longitude,altitud_respecto_suelo:point.altitude,azimut:point.azimuth,inclinacion:point.inclination,rotacion:point.rotation,radio_activacion:point.activationRadius,escala_visualizacion:point.scale});
}

/* ==========================================================
   Recursos reutilizables
   ========================================================== */

/** @brief Lista los recursos disponibles mediante fn_consultar_recursos_3d. */
export async function listResources(session: Session): Promise<RoutineObject[]> {
  return readFunction(session,"SELECT * FROM rutasvzla.fn_consultar_recursos_3d()",[]);
}

/** @brief Registra los metadatos de un recurso mediante sp_registrar_recurso_3d. */
export async function createResource(session: Session, draft: ResourceDraft): Promise<void> {
  await callProcedure(session,"CALL rutasvzla.sp_registrar_recurso_3d($1, $2, $3, $4, $5, $6)",resourceValues(draft));
}

/** @brief Actualiza el recurso; PostgreSQL propaga el cambio de su clave. */
export async function updateResource(session: Session, oldId: number, draft: ResourceDraft): Promise<void> {
  await callProcedure(session,"CALL rutasvzla.sp_modificar_recurso_3d($1, $2, $3, $4, $5, $6, $7)",[oldId,...resourceValues(draft)]);
}

/** @brief Solicita el borrado; el gestor impide eliminar un recurso en uso. */
export async function deleteResource(session: Session,id: number): Promise<void> {
  await callProcedure(session,"CALL rutasvzla.sp_eliminar_recurso_3d($1)",[id]);
}

/** @brief Recupera los puntos que utilizan un recurso. */
export async function listResourceUses(session: Session,id: number): Promise<RoutineObject[]> {
  return readObjects(session,"SELECT rutasvzla.fn_consultar_usos_recurso_3d($1) AS result",[id]);
}

/* ==========================================================
   Anclajes geoespaciales
   ========================================================== */

/** @brief Lista los anclajes del hito con los recursos y enlaces asociados. */
export async function listAnchors(session: Session,key: HitoKey): Promise<RoutineObject[]> {
  return readObjects(session,"SELECT rutasvzla.fn_consultar_anclajes($1, $2, $3, $4) AS result",landmarkValues(key));
}

/**
 * Registra un anclaje y sus asociaciones en una única operación.
 * @param key - Identificación del hito.
 * @param draft - Punto, recurso e hipervínculos.
 * @see sp_registrar_anclaje
 */
export async function createAnchor(session: Session,key: HitoKey,draft: AnchorDraft): Promise<void> {
  await callProcedure(session,"CALL rutasvzla.sp_registrar_anclaje($1, $2, $3, $4, $5::jsonb, $6, $7::text[])",[...landmarkValues(key),pointJson(draft.point),draft.resourceId,draft.links]);
}

/** @brief Modifica un anclaje conservando la clave anterior para localizarlo. */
export async function updateAnchor(session: Session,key: HitoKey,oldPoint: PointKey,draft: AnchorDraft): Promise<void> {
  await callProcedure(session,"CALL rutasvzla.sp_modificar_anclaje($1, $2, $3, $4, $5, $6, $7, $8::jsonb, $9, $10::text[])",[...landmarkValues(key),...pointValues(oldPoint),pointJson(draft.point),draft.resourceId,draft.links]);
}

/** @brief Elimina el punto sin eliminar el recurso reutilizable. */
export async function deleteAnchor(session: Session,key: HitoKey,point: PointKey): Promise<void> {
  await callProcedure(session,"CALL rutasvzla.sp_eliminar_anclaje($1, $2, $3, $4, $5, $6, $7)",[...landmarkValues(key),...pointValues(point)]);
}

/** @brief Posición de origen; la elevación no representa altura sobre el suelo. */
export interface VisitorPosition {
  latitude: number;
  longitude: number;
  elevation: number;
}

/**
 * Recupera los recursos cercanos calculados exclusivamente por PostgreSQL.
 * @param session - Sesión validada de visitante.
 * @param position - Latitud, longitud y elevación de origen.
 * @returns Colección de puntos con recurso y enlaces, incluso si está vacía.
 * @see fn_recursos_3d_cercanos
 * @security El gestor comprueba rol e identidad; no recibe una cuenta del navegador.
 */
export async function nearbyResources(session: Session, position: VisitorPosition): Promise<RoutineObject[]> {
  return readObjects(session, "SELECT rutasvzla.fn_recursos_3d_cercanos($1, $2, $3) AS result",
    [position.latitude, position.longitude, position.elevation]);
}
