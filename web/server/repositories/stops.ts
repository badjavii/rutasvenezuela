/**
 * @file stops.ts
 * @author Sebastián Armas
 * @brief V16 · Paradas de transporte del administrador (HU-16).
 * @security Requiere una sesión de administrador validada por la capa de aplicación; el
 * gestor comprueba la cuenta y vuelve a exigir RR-31 a RR-33, RR-101, RR-104 y RR-105.
 */
import "server-only";
import { withActor } from "../db/actor";
import type { DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import type { PickerOption } from "@/components/forms/multi-picker";
import type { StopRow } from "@/components/views/roads/roads-views";
import type { RoadSegments, StopDraft } from "@/components/views/roads/stop-form";
import { encodeLandmarkKey } from "@/lib/landmark-key";
import type { LandmarkKey } from "@/lib/landmark-key";
import { groupSchedule } from "@/lib/schedule";
import type { ScheduleEntry, WeekDay } from "@/lib/schedule";
import type { SegmentKey } from "@/lib/segment-key";
import { callProcedure, readFunction, textField } from "./routine";

export interface StopInput {
  code: string;
  name: string;
  modality: string;
  status: string;
  fare: number;
  frequency: number;
  capacity: number;
  adequacy: string;
  equipment: string[];
  latitude: number;
  longitude: number;
  elevation: number;
  segment: SegmentKey;
  schedule: ScheduleEntry[];
  nearby: LandmarkKey[];
}

export interface StopOptions {
  roads: RoadSegments[];
  landmarks: PickerOption[];
}

function integer(value: unknown, column: string): number {
  const parsed = Number(value);
  if (value === null || value === undefined || typeof value === "boolean" || !Number.isInteger(parsed)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

// PostgreSQL entrega NUMERIC como texto para no perder precisión.
function decimal(value: unknown, column: string): number {
  const parsed = Number(value);
  if (value === null || value === undefined || typeof value === "boolean" || Number.isNaN(parsed)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

function toStop(row: Record<string, unknown>): StopRow {
  return {
    code: textField(row, "codigo_terminal"),
    name: textField(row, "nombre_parada"),
    modality: textField(row, "modalidad"),
    road: textField(row, "nombre_via"),
    segment: integer(row.numero_tramo, "numero_tramo"),
    status: textField(row, "estado_parada"),
    fare: decimal(row.tarifa_basica, "tarifa_basica"),
    frequency: integer(row.frecuencia_paso, "frecuencia_paso"),
    capacity: integer(row.aforo_maximo, "aforo_maximo"),
  };
}

/**
 * Lista todas las paradas con su vía, su tramo y su operación (HU-16.2, criterio 1).
 * @see fn_consultar_paradas
 */
export async function loadStops(session: Session): Promise<StopRow[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_paradas(NULL, NULL, NULL)", []);
  return rows.map(toStop);
}

function landmarkOption(key: LandmarkKey): PickerOption {
  return { value: encodeLandmarkKey(key), label: key.name, detail: key.parish + " · " + key.municipality };
}

/**
 * Vías con sus tramos para ubicar la parada (HU-16.1, criterio 6) e hitos para elegir
 * los cercanos (criterio 7). Se ofrecen todas las vías: la que está cerrada la rechaza el
 * gestor con su mensaje, y una parada ya ubicada en ella conserva su tramo al editarse.
 * @see fn_consultar_vias
 * @see fn_consultar_tramos
 * @see fn_elementos_ruta_fija
 */
export async function loadStopOptions(session: Session): Promise<StopOptions> {
  async function operation(client: DatabaseClient): Promise<StopOptions> {
    const roads: RoadSegments[] = [];
    const listed = await client.query("SELECT * FROM rutasvzla.fn_consultar_vias(NULL, NULL)", []);
    for (const row of listed.rows as Record<string, unknown>[]) {
      const road = { state: textField(row, "nombre_estado"), municipality: textField(row, "nombre_municipio"), name: textField(row, "nombre_via") };
      const segments = await client.query("SELECT * FROM rutasvzla.fn_consultar_tramos($1, $2, $3)", [road.state, road.municipality, road.name]);
      const numbers: number[] = [];
      for (const segment of segments.rows as Record<string, unknown>[]) {
        numbers.push(integer(segment.numero_tramo, "numero_tramo"));
      }
      roads.push({ road: road, segments: numbers });
    }
    const landmarks: PickerOption[] = [];
    const elements = await client.query("SELECT * FROM rutasvzla.fn_elementos_ruta_fija()", []);
    for (const row of elements.rows as Record<string, unknown>[]) {
      if (row.tipo === "hito") {
        landmarks.push(landmarkOption({
          state: textField(row, "nombre_estado"),
          municipality: textField(row, "nombre_municipio"),
          parish: textField(row, "nombre_parroquia"),
          name: textField(row, "nombre"),
        }));
      }
    }
    return { roads: roads, landmarks: landmarks };
  }
  return withActor(session, operation);
}

function records(value: unknown, column: string): Record<string, unknown>[] {
  if (!Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  const found: Record<string, unknown>[] = [];
  for (const item of value) {
    if (typeof item !== "object" || item === null || Array.isArray(item)) {
      throw new Error("Respuesta inesperada del gestor: " + column);
    }
    found.push(item as Record<string, unknown>);
  }
  return found;
}

function nearbyOf(row: Record<string, unknown>): LandmarkKey[] {
  const found: LandmarkKey[] = [];
  for (const item of records(row.hitos_cercanos, "hitos_cercanos")) {
    found.push({
      state: textField(item, "estado"),
      municipality: textField(item, "municipio"),
      parish: textField(item, "parroquia"),
      name: textField(item, "hito"),
    });
  }
  return found;
}

function scheduleOf(row: Record<string, unknown>): ScheduleEntry[] {
  const entries: ScheduleEntry[] = [];
  for (const item of records(row.horarios, "horarios")) {
    entries.push({
      day: textField(item, "dia") as WeekDay,
      opens: textField(item, "apertura").slice(0, 5),
      closes: textField(item, "cierre").slice(0, 5),
    });
  }
  return entries;
}

function equipmentOf(value: unknown): string[] {
  const found: string[] = [];
  if (Array.isArray(value)) {
    for (const item of value) {
      if (typeof item === "string") {
        found.push(item);
      }
    }
  }
  return found;
}

// La tarifa se muestra con coma decimal, como la escribe el administrador.
function fareText(value: unknown): string {
  return decimal(value, "tarifa_basica").toFixed(2).replace(".", ",");
}

function toDraft(row: Record<string, unknown>): StopDraft {
  return {
    code: textField(row, "codigo_terminal"),
    name: textField(row, "nombre_parada"),
    modality: textField(row, "modalidad"),
    status: textField(row, "estado_parada"),
    fare: fareText(row.tarifa_basica),
    frequency: String(integer(row.frecuencia_paso, "frecuencia_paso")),
    capacity: String(integer(row.aforo_maximo, "aforo_maximo")),
    adequacy: textField(row, "nivel_adecuacion"),
    schedule: groupSchedule(scheduleOf(row)),
    equipment: equipmentOf(row.equipamiento),
    road: { state: textField(row, "nombre_estado"), municipality: textField(row, "nombre_municipio"), name: textField(row, "nombre_via") },
    segment: integer(row.numero_tramo, "numero_tramo"),
    latitude: textField(row, "latitud"),
    longitude: textField(row, "longitud"),
    elevation: textField(row, "elevacion"),
    nearby: nearbyOf(row).map(landmarkOption),
  };
}

const DETAIL = "SELECT * FROM rutasvzla.fn_consultar_parada($1)";

/**
 * Lee una parada con su horario, su ubicación y sus hitos cercanos (HU-16.2, criterio 2).
 * @return La parada, o null si no existe.
 * @see fn_consultar_parada
 */
export async function loadStop(session: Session, code: string): Promise<StopDraft | null> {
  const rows = await readFunction(session, DETAIL, [code]);
  if (rows.length === 0) {
    return null;
  }
  return toDraft(rows[0]);
}

function operationValues(input: StopInput): unknown[] {
  const days: string[] = [];
  const opens: string[] = [];
  const closes: string[] = [];
  for (const entry of input.schedule) {
    days.push(entry.day);
    opens.push(entry.opens);
    closes.push(entry.closes);
  }
  const road = input.segment.road;
  return [
    input.name, input.modality, input.fare, input.adequacy, input.status, input.frequency, input.capacity, input.equipment,
    input.latitude, input.longitude, input.elevation, road.state, road.municipality, road.name, input.segment.number,
    days, opens, closes,
  ];
}

function sameLandmark(first: LandmarkKey, second: LandmarkKey): boolean {
  return first.state === second.state && first.municipality === second.municipality && first.parish === second.parish &&
    first.name === second.name;
}

function containsLandmark(list: LandmarkKey[], key: LandmarkKey): boolean {
  for (const item of list) {
    if (sameLandmark(item, key)) {
      return true;
    }
  }
  return false;
}

function nearbyValues(code: string, key: LandmarkKey): unknown[] {
  return [code, key.state, key.municipality, key.parish, key.name];
}

/**
 * Registra una parada o modifica la que tenía el código anterior, y deja como cercanos
 * exactamente los hitos elegidos, en una transacción (HU-16.1 y HU-16.3).
 * @see sp_registrar_parada
 * @see sp_modificar_parada
 * @see sp_agregar_hito_cercano
 * @see sp_quitar_hito_cercano
 */
export async function saveStop(session: Session, previousCode: string | null, input: StopInput): Promise<void> {
  async function operation(client: DatabaseClient): Promise<void> {
    let current: LandmarkKey[] = [];
    if (previousCode === null) {
      await client.query(
        "CALL rutasvzla.sp_registrar_parada($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19)",
        [input.code, ...operationValues(input)],
      );
    } else {
      const found = await client.query(DETAIL, [previousCode]);
      for (const row of found.rows as Record<string, unknown>[]) {
        current = nearbyOf(row);
      }
      await client.query(
        "CALL rutasvzla.sp_modificar_parada($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20)",
        [previousCode, input.code, ...operationValues(input)],
      );
    }
    for (const landmark of current) {
      if (!containsLandmark(input.nearby, landmark)) {
        await client.query("CALL rutasvzla.sp_quitar_hito_cercano($1, $2, $3, $4, $5)", nearbyValues(input.code, landmark));
      }
    }
    for (const landmark of input.nearby) {
      if (!containsLandmark(current, landmark)) {
        await client.query("CALL rutasvzla.sp_agregar_hito_cercano($1, $2, $3, $4, $5)", nearbyValues(input.code, landmark));
      }
    }
  }
  await withActor(session, operation);
}

/**
 * Elimina una parada con sus datos; el gestor la conserva si una ruta la usa (HU-16.4).
 * @see sp_eliminar_parada
 */
export async function deleteStop(session: Session, code: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_parada($1)", [code]);
}
