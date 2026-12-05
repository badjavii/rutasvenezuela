/**
 * @file my-routes.ts
 * @author Sebastián Armas
 * @brief V07 · Mis rutas del visitante (HU-25).
 * @security Requiere una sesión de visitante validada por la capa de aplicación; el gestor
 * resuelve el visitante con fn_visitante_actual y solo deja ver, cambiar o eliminar sus
 * propias rutas.
 */
import "server-only";
import type { Session } from "../db/session";
import type { SequenceItem } from "@/components/forms/sequence-editor";
import type { MyRouteSummary } from "@/components/views/my-routes/my-routes";
import type { DynamicRouteDraft, TransportPreference, Visibility } from "@/components/views/my-routes/route-editor";
import { encodeLandmarkKey } from "@/lib/landmark-key";
import type { LandmarkKey } from "@/lib/landmark-key";
import type { RouteKey } from "@/lib/route-links";
import { callProcedure, readFunction, textField } from "./routine";

export interface MyRouteInput {
  name: string;
  /** Hitos en orden de visita: el primero es el origen y fija el estado y el municipio. */
  landmarks: LandmarkKey[];
  transport: TransportPreference;
  visibility: Visibility;
  durationMinutes: number | null;
  bestStart: string | null;
  difficulty: string | null;
}

const TRANSPORTS: TransportPreference[] = ["a pie", "bicicleta", "transporte público", "vehículo adaptado"];

function integer(value: unknown, column: string): number {
  const parsed = Number(value);
  if (value === null || value === undefined || typeof value === "boolean" || !Number.isInteger(parsed)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

function optionalText(row: Record<string, unknown>, column: string): string | null {
  if (row[column] === null || row[column] === undefined) {
    return null;
  }
  return textField(row, column);
}

function visibilityOf(row: Record<string, unknown>): Visibility {
  const value = textField(row, "visibilidad");
  if (value !== "privada" && value !== "pública") {
    throw new Error("Respuesta inesperada del gestor: visibilidad");
  }
  return value;
}

function transportOf(row: Record<string, unknown>): TransportPreference {
  const value = textField(row, "preferencia_transporte");
  for (const transport of TRANSPORTS) {
    if (transport === value) {
      return transport;
    }
  }
  throw new Error("Respuesta inesperada del gestor: preferencia_transporte");
}

function toSummary(row: Record<string, unknown>): MyRouteSummary {
  return {
    key: { state: textField(row, "nombre_estado"), municipality: textField(row, "nombre_municipio"), name: textField(row, "nombre_ruta") },
    visibility: visibilityOf(row),
    landmarks: integer(row.hitos, "hitos"),
    journeys: integer(row.recorridos, "recorridos"),
  };
}

/**
 * Lista las rutas dinámicas del visitante, privadas y públicas, con sus hitos y sus
 * recorridos (HU-25.2, criterio 1).
 * @see fn_consultar_mis_rutas
 */
export async function loadMyRoutes(session: Session): Promise<MyRouteSummary[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_mis_rutas()", []);
  return rows.map(toSummary);
}

function landmarkOption(landmark: LandmarkKey): SequenceItem {
  return { value: encodeLandmarkKey(landmark), label: landmark.name, detail: landmark.parish + " · " + landmark.municipality };
}

function toLandmarkOption(row: Record<string, unknown>): SequenceItem {
  return landmarkOption({
    state: textField(row, "nombre_estado"),
    municipality: textField(row, "nombre_municipio"),
    parish: textField(row, "nombre_parroquia"),
    name: textField(row, "nombre_hito"),
  });
}

/**
 * Hitos registrados que el visitante puede poner en su ruta (HU-25.1, criterio 1).
 * @see fn_hitos_ruta_dinamica
 */
export async function loadMyLandmarkOptions(session: Session): Promise<SequenceItem[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_hitos_ruta_dinamica()", []);
  return rows.map(toLandmarkOption);
}

function isNotFound(error: unknown): boolean {
  return typeof error === "object" && error !== null && "code" in error && error.code === "P0002";
}

function steps(value: unknown): Record<string, unknown>[] {
  if (!Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: hitos");
  }
  const found: Record<string, unknown>[] = [];
  for (const item of value) {
    if (typeof item !== "object" || item === null || Array.isArray(item)) {
      throw new Error("Respuesta inesperada del gestor: hitos");
    }
    found.push(item as Record<string, unknown>);
  }
  return found;
}

// Busca la etiqueta del hito entre las opciones; si no está, la arma con su clave.
function optionFor(landmark: LandmarkKey, options: SequenceItem[]): SequenceItem {
  const value = encodeLandmarkKey(landmark);
  for (const option of options) {
    if (option.value === value) {
      return option;
    }
  }
  return landmarkOption(landmark);
}

/**
 * Lee una ruta propia con sus hitos en orden para editarla (HU-25.2, criterio 2). La ruta
 * de otro visitante responde igual que una que no existe: null.
 * @see fn_consultar_mi_ruta
 */
export async function loadMyRoute(session: Session, key: RouteKey, options: SequenceItem[]): Promise<DynamicRouteDraft | null> {
  let rows: Record<string, unknown>[] = [];
  try {
    rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_mi_ruta($1, $2, $3)", [key.state, key.municipality, key.name]);
  } catch (error) {
    if (isNotFound(error)) {
      return null;
    }
    throw error;
  }
  if (rows.length === 0) {
    return null;
  }
  const row = rows[0];
  const landmarks: SequenceItem[] = [];
  for (const step of steps(row.hitos)) {
    landmarks.push(optionFor({
      state: textField(step, "estado"),
      municipality: textField(step, "municipio"),
      parish: textField(step, "parroquia"),
      name: textField(step, "nombre"),
    }, options));
  }
  let duration: number | null = null;
  if (row.duracion_estimada !== null && row.duracion_estimada !== undefined) {
    duration = integer(row.duracion_estimada, "duracion_estimada");
  }
  let bestStart = optionalText(row, "mejor_horario_inicio");
  if (bestStart !== null) {
    bestStart = bestStart.slice(0, 5);
  }
  return {
    key: key,
    landmarks: landmarks,
    transport: transportOf(row),
    visibility: visibilityOf(row),
    durationMinutes: duration,
    bestStart: bestStart,
    difficulty: optionalText(row, "nivel_dificultad"),
  };
}

function landmarksJson(landmarks: LandmarkKey[]): string {
  const list: Record<string, string>[] = [];
  for (const landmark of landmarks) {
    list.push({ tipo: "hito", estado: landmark.state, municipio: landmark.municipality, parroquia: landmark.parish, nombre: landmark.name });
  }
  return JSON.stringify(list);
}

/**
 * Registra una ruta dinámica o modifica la que tenía la clave anterior (HU-25.1 y
 * HU-25.3). La ruta toma el estado y el municipio de su hito de origen.
 * @param previous - Clave actual de la ruta, o null para registrar una nueva.
 * @returns La clave con la que queda la ruta.
 * @see sp_registrar_ruta_dinamica
 * @see sp_modificar_ruta_dinamica
 */
export async function saveMyRoute(session: Session, previous: RouteKey | null, input: MyRouteInput): Promise<RouteKey> {
  const origin = input.landmarks[0];
  if (origin === undefined) {
    throw new Error("La ruta necesita su hito de origen.");
  }
  const key: RouteKey = { state: origin.state, municipality: origin.municipality, name: input.name };
  const landmarks = landmarksJson(input.landmarks);
  if (previous === null) {
    await callProcedure(session, "CALL rutasvzla.sp_registrar_ruta_dinamica($1, $2, $3, $4, $5, $6, $7, $8, $9)", [
      key.state, key.municipality, key.name, input.visibility, input.transport, input.durationMinutes, input.bestStart,
      input.difficulty, landmarks,
    ]);
    return key;
  }
  await callProcedure(session, "CALL rutasvzla.sp_modificar_ruta_dinamica($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)", [
    previous.state, previous.municipality, previous.name, key.state, key.municipality, key.name, input.visibility,
    input.transport, input.durationMinutes, input.bestStart, input.difficulty, landmarks,
  ]);
  return key;
}

/**
 * Elimina una ruta propia; el gestor la conserva si tiene recorridos, experiencias o
 * evaluaciones (HU-25.4).
 * @see sp_eliminar_ruta_dinamica
 */
export async function deleteMyRoute(session: Session, key: RouteKey): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_ruta_dinamica($1, $2, $3)", [key.state, key.municipality, key.name]);
}
