/**
 * @file heritage.ts
 * @author Javier Otero
 * @brief Repositorio de categorías, hitos y ficha del visitante (HU-10, HU-11 y HU-01).
 * @security Requiere una sesión validada por la capa de aplicación;
 * la identidad y autorización de negocio se comprueban en PostgreSQL.
 */
import "server-only";
import type { Session } from "../db/session";
import type { HitoKey } from "./events";
import { callProcedure, readFunction, textField } from "./routine";
import { readObject } from "./routine-result";
import type { RoutineObject } from "./routine-result";

export interface LandmarkSchedule { day: string; opens: string; closes: string; }
export interface SegmentKey { state: string; municipality: string; road: string; number: number; }
export interface LandmarkDraft {
  key: HitoKey;
  description: string;
  freeAccess: boolean;
  status: string;
  height: number | null;
  latitude: number;
  longitude: number;
  elevation: number;
  categories: string[];
  schedules: LandmarkSchedule[];
  segment: SegmentKey | null;
}

/** @brief Conserva el orden de la clave compuesta del hito. */
export function landmarkValues(key: HitoKey): string[] {
  return [key.state, key.municipality, key.parish, key.name];
}

/** @brief Adapta el identificador del hito al contrato JSON de PostgreSQL. */
export function landmarkJson(key: HitoKey): RoutineObject {
  return { nombre_estado: key.state, nombre_municipio: key.municipality, nombre_parroquia: key.parish, nombre_hito: key.name };
}

/** @brief Adapta el identificador de un tramo al modelo relacional. */
export function segmentJson(key: SegmentKey): RoutineObject {
  return { nombre_estado: key.state, nombre_municipio: key.municipality, nombre_via: key.road, numero_tramo: key.number };
}

/**
 * Construye los parámetros de la escritura de un hito.
 * @param draft - Datos y asociaciones proporcionados por la aplicación.
 * @returns Parámetros ordenados conforme a sp_registrar_hito.
 * @note No verifica reglas de negocio: se delegan al gestor.
 */
function draftValues(draft: LandmarkDraft): unknown[] {
  const schedules: RoutineObject[] = [];
  for (const schedule of draft.schedules) {
    schedules.push({ dia_semana: schedule.day, hora_apertura: schedule.opens, hora_cierre: schedule.closes });
  }
  // El contrato de se_ubica_en distingue los nombres del territorio del tramo.
  let segment: string | null = null;
  if (draft.segment !== null) {
    segment = JSON.stringify({ estado_tramo: draft.segment.state, municipio_tramo: draft.segment.municipality, nombre_via: draft.segment.road, numero_tramo: draft.segment.number });
  }
  return [...landmarkValues(draft.key), draft.description, draft.freeAccess, draft.status, draft.height, draft.latitude, draft.longitude, draft.elevation, draft.categories, JSON.stringify(schedules), segment];
}

/* ==========================================================
   Categorías patrimoniales
   ========================================================== */

/** @brief Lista las denominaciones mediante fn_consultar_categorias. */
export async function listCategories(session: Session): Promise<string[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_categorias()", []);
  function denomination(row: RoutineObject): string { return textField(row, "denominacion"); }
  return rows.map(denomination);
}

/**
 * Registra una categoría.
 * @param session - Sesión administrativa validada.
 * @param name - Denominación nueva.
 * @see sp_registrar_categoria
 */
export async function createCategory(session: Session, name: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_registrar_categoria($1)", [name]);
}

/** @brief Cambia la denominación mediante sp_modificar_categoria. */
export async function updateCategory(session: Session, oldName: string, newName: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_modificar_categoria($1, $2)", [oldName, newName]);
}

/** @brief Solicita la eliminación; PostgreSQL impide dejar hitos sin categoría. */
export async function deleteCategory(session: Session, name: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_categoria($1)", [name]);
}

/* ==========================================================
   Hitos y ficha pública del visitante
   ========================================================== */

/** @brief Recupera el catálogo administrativo mediante fn_consultar_hitos. */
export async function listLandmarks(session: Session): Promise<RoutineObject[]> {
  return readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_hitos()", []);
}

/**
 * Solicita el alta atómica de un hito con sus asociaciones.
 * @param session - Sesión administrativa validada.
 * @param draft - Hito, ubicación, categorías, horarios y tramo opcional.
 * @see sp_registrar_hito
 * @transaction Una sola llamada dentro de withActor.
 */
export async function createLandmark(session: Session, draft: LandmarkDraft): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_registrar_hito($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12::varchar[], $13::jsonb, $14::jsonb)", draftValues(draft));
}

/**
 * Modifica un hito y sus asociaciones conservando la clave anterior.
 * @param oldKey - Clave compuesta que identifica el registro existente.
 * @param draft - Nuevo estado y asociaciones solicitados.
 * @see sp_modificar_hito
 */
export async function updateLandmark(session: Session, oldKey: HitoKey, draft: LandmarkDraft): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_modificar_hito($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16::varchar[], $17::jsonb, $18::jsonb)", [...landmarkValues(oldKey), ...draftValues(draft)]);
}

/** @brief Solicita el borrado de un hito; las FK determinan las dependencias. */
export async function deleteLandmark(session: Session, key: HitoKey): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_hito($1, $2, $3, $4)", landmarkValues(key));
}

/** @brief Recupera la ficha administrativa con asociaciones. */
export async function getLandmark(session: Session, key: HitoKey): Promise<RoutineObject> {
  return readObject(session, "SELECT rutasvzla.fn_consultar_hito($1, $2, $3, $4) AS result", landmarkValues(key));
}

/**
 * Recupera la ficha visible al visitante autenticado.
 * @param session - Sesión del visitante validada por el servidor.
 * @param key - Clave compuesta del hito.
 * @returns Ficha JSON con categorías, ubicación, horarios, eventos y rutas visibles.
 * @see fn_ficha_hito
 */
export async function getLandmarkProfile(session: Session, key: HitoKey): Promise<RoutineObject> {
  return readObject(session, "SELECT rutasvzla.fn_ficha_hito($1, $2, $3, $4) AS result", landmarkValues(key));
}
