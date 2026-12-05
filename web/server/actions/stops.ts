"use server";
/**
 * @file stops.ts
 * @author Sebastián Armas
 * @brief Acciones de V16 · Paradas (HU-16.1, HU-16.3 y HU-16.4).
 * @security La sesión se verifica en el servidor; el gestor comprueba que la cuenta sea
 * de un administrador y vuelve a exigir RR-31 a RR-33, RR-101, RR-104, RR-105 y la vía
 * habilitada.
 */
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { STOP_EQUIPMENT, STOP_MODALITIES, STOP_STATUSES } from "@/lib/catalog-values";
import { parseDecimal } from "@/lib/decimal";
import { submittedLists, submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";
import { decodeLandmarkKey } from "@/lib/landmark-key";
import type { LandmarkKey } from "@/lib/landmark-key";
import { decodeEntry } from "@/lib/schedule";
import type { ScheduleEntry } from "@/lib/schedule";
import { decodeSegmentKey } from "@/lib/segment-key";
import type { SegmentKey } from "@/lib/segment-key";
import { getVerifiedSession } from "../db/verified-session";
import type { Session } from "../db/session";
import { deleteStop, saveStop } from "../repositories/stops";

const STOPS = "/admin/vias/paradas";
const ROADS = "/admin/vias";
const STOP_FIELDS = ["codigo", "nombre", "modalidad", "estado_parada", "tarifa", "frecuencia", "aforo", "adecuacion", "latitud", "longitud", "elevacion"];
// Valores de ck_parada_transporte_nivel_adecuacion.
const ADEQUACY_LEVELS = ["baja", "media", "alta"];
const NO_SESSION: FormState = { status: "error", message: "No hay una sesión autorizada para esta operación.", fieldErrors: {} };
const INTEGER = /^[0-9]{1,9}$/;

async function adminSession(): Promise<Session | null> {
  const session = await getVerifiedSession();
  if (session === null || session.role !== "rol_administrador") {
    return null;
  }
  return session;
}

function text(data: FormData, name: string): string {
  const value = data.get(name);
  if (typeof value !== "string") {
    return "";
  }
  return value.trim();
}

function texts(data: FormData, name: string): string[] {
  const found: string[] = [];
  for (const value of data.getAll(name)) {
    if (typeof value === "string") {
      found.push(value);
    }
  }
  return found;
}

function errorField(error: unknown, name: string): string {
  if (typeof error === "object" && error !== null && name in error) {
    const value = (error as Record<string, unknown>)[name];
    if (typeof value === "string") {
      return value;
    }
  }
  return "";
}

function failed(message: string): FormState {
  return { status: "error", message: message, fieldErrors: {} };
}

function validText(value: string, limit: number): boolean {
  return value !== "" && value.length <= limit;
}

function scheduleOf(data: FormData): ScheduleEntry[] | null {
  const entries: ScheduleEntry[] = [];
  for (const value of texts(data, "horario")) {
    const entry = decodeEntry(value);
    if (entry === null) {
      return null;
    }
    entries.push(entry);
  }
  return entries;
}

function nearbyOf(data: FormData): LandmarkKey[] | null {
  const found: LandmarkKey[] = [];
  for (const value of texts(data, "cercano")) {
    const key = decodeLandmarkKey(value);
    if (key === null) {
      return null;
    }
    found.push(key);
  }
  return found;
}

// Mensaje de cada regla que el gestor vuelve a exigir, por su código y su restricción.
function databaseErrors(error: unknown, code: string, previous: string | null, segment: SegmentKey): FormState {
  const sqlState = errorField(error, "code");
  const detail = errorField(error, "message");
  const constraint = errorField(error, "constraint");
  const fieldErrors: Record<string, string> = {};
  let message = "No se pudo guardar la parada. Inténtalo de nuevo.";
  if (sqlState === "23505" && constraint === "pk_parada_transporte") {
    fieldErrors.codigo = "Ya existe una parada con el código " + code + ". Cada parada tiene su propio código oficial de terminal.";
  } else if (sqlState === "23514" && detail.includes("vía habilitada")) {
    fieldErrors.tramo = segment.road.name + " no está habilitada. Elige un tramo de una vía habilitada.";
  } else if (sqlState === "23514" && (detail.startsWith("RR-101") || detail.startsWith("RR-33"))) {
    fieldErrors.horario = "Dos franjas del mismo día se cruzan. Ajusta sus horas.";
  } else if (constraint === "ck_ubicacion_geografica_latitud") {
    fieldErrors.latitud = "La latitud va de -90 a 90.";
  } else if (constraint === "ck_ubicacion_geografica_longitud") {
    fieldErrors.longitud = "La longitud va de -180 a 180.";
  } else if (constraint === "ck_parada_transporte_tarifa") {
    fieldErrors.tarifa = "La tarifa no puede ser negativa.";
  } else if (constraint === "ck_parada_transporte_frecuencia") {
    fieldErrors.frecuencia = "La frecuencia de paso debe ser mayor que cero.";
  } else if (constraint === "ck_parada_transporte_aforo") {
    fieldErrors.aforo = "El aforo máximo debe ser mayor que cero.";
  } else if (sqlState === "22003") {
    message = "Un número es demasiado grande. Revisa la tarifa, las coordenadas y la elevación.";
  } else if (sqlState === "23503" && constraint === "fk_esta_en_tramo") {
    fieldErrors.tramo = "El tramo " + segment.number + " de " + segment.road.name + " ya no existe. Elige otro.";
  } else if (sqlState === "23503") {
    fieldErrors.cercano = "Un hito elegido ya no existe. Vuelve a cargar la página.";
  } else if (sqlState === "P0002" && previous !== null) {
    message = "La parada " + previous + " ya no existe. Vuelve a la lista.";
  }
  if (Object.keys(fieldErrors).length > 0) {
    message = "Revisa los campos marcados.";
  }
  return { status: "error", message: message, fieldErrors: fieldErrors };
}

/**
 * Registra o modifica una parada con su operación, su horario, su ubicación, su tramo y
 * sus hitos cercanos, y lleva a su edición (HU-16.1 y HU-16.3).
 */
export async function saveStopAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const values = { ...submittedValues(data, STOP_FIELDS), ...submittedLists(data, ["equipamiento"]) };
  const fieldErrors: Record<string, string> = {};
  const code = text(data, "codigo");
  const name = text(data, "nombre");
  const modality = text(data, "modalidad");
  const status = text(data, "estado_parada");
  const adequacy = text(data, "adecuacion");
  const fare = parseDecimal(text(data, "tarifa"));
  const latitude = parseDecimal(text(data, "latitud"));
  const longitude = parseDecimal(text(data, "longitud"));
  const elevation = parseDecimal(text(data, "elevacion"));
  const segment = decodeSegmentKey(text(data, "tramo"));
  const schedule = scheduleOf(data);
  const nearby = nearbyOf(data);
  const equipment = texts(data, "equipamiento");
  if (!validText(code, 30)) {
    fieldErrors.codigo = "Escribe el código oficial de terminal, de hasta 30 caracteres.";
  }
  if (!validText(name, 100)) {
    fieldErrors.nombre = "Escribe el nombre de la parada.";
  }
  if (!STOP_MODALITIES.includes(modality)) {
    fieldErrors.modalidad = "Elige la modalidad.";
  }
  if (!STOP_STATUSES.includes(status)) {
    fieldErrors.estado_parada = "Elige el estado de la parada.";
  }
  if (!ADEQUACY_LEVELS.includes(adequacy)) {
    fieldErrors.adecuacion = "Elige el nivel de adecuación.";
  }
  if (fare === null) {
    fieldErrors.tarifa = "Escribe la tarifa en bolívares, por ejemplo 3,50.";
  }
  if (!INTEGER.test(text(data, "frecuencia"))) {
    fieldErrors.frecuencia = "Escribe la frecuencia de paso en minutos enteros.";
  }
  if (!INTEGER.test(text(data, "aforo"))) {
    fieldErrors.aforo = "Escribe el aforo como un número entero de personas.";
  }
  if (latitude === null) {
    fieldErrors.latitud = "Escribe la latitud, por ejemplo 10,5061.";
  }
  if (longitude === null) {
    fieldErrors.longitud = "Escribe la longitud, por ejemplo -66,9146.";
  }
  if (elevation === null) {
    fieldErrors.elevacion = "Escribe la elevación en metros.";
  }
  if (segment === null) {
    fieldErrors.tramo = "Elige la vía y el tramo de la parada.";
  }
  if (schedule === null) {
    fieldErrors.horario = "Revisa el horario: cada franja tiene días, apertura y cierre.";
  } else if (schedule.length === 0) {
    fieldErrors.horario = "Agrega al menos una franja de horario.";
  }
  for (const item of equipment) {
    if (!STOP_EQUIPMENT.includes(item)) {
      fieldErrors.equipamiento = "Elige el equipamiento de la lista.";
    }
  }
  if (nearby === null) {
    fieldErrors.cercano = "Un hito elegido no es válido. Vuelve a cargar la página.";
  }
  if (Object.keys(fieldErrors).length > 0 || fare === null || latitude === null || longitude === null || elevation === null ||
    segment === null || schedule === null || nearby === null) {
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: values };
  }
  let previous: string | null = text(data, "parada_codigo");
  if (!validText(previous, 30)) {
    previous = null;
  }
  try {
    await saveStop(session, previous, {
      code: code, name: name, modality: modality, status: status, fare: fare,
      frequency: Number(text(data, "frecuencia")), capacity: Number(text(data, "aforo")), adequacy: adequacy,
      equipment: equipment, latitude: latitude, longitude: longitude, elevation: elevation,
      segment: segment, schedule: schedule, nearby: nearby,
    });
  } catch (error) {
    return { ...databaseErrors(error, code, previous, segment), values: values };
  }
  revalidatePath(STOPS);
  revalidatePath(ROADS);
  redirect(STOPS + "?" + new URLSearchParams({ editar: code }).toString());
}

/** Elimina una parada con sus datos, salvo que una ruta la use (HU-16.4). */
export async function deleteStopAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const code = text(data, "parada");
  if (!validText(code, 30)) {
    return failed("La parada elegida no es válida.");
  }
  try {
    await deleteStop(session, code);
  } catch (error) {
    const sqlState = errorField(error, "code");
    if (sqlState === "23503" || sqlState === "23001") {
      return failed("La parada " + code + " no se elimina porque forma parte de una ruta. Quítala de la secuencia de la ruta antes de eliminarla.");
    }
    if (sqlState === "P0002") {
      return failed("La parada " + code + " ya no existe.");
    }
    return failed("No se pudo eliminar la parada. Inténtalo de nuevo.");
  }
  revalidatePath(STOPS);
  revalidatePath(ROADS);
  return { status: "ok", message: "Se eliminó la parada " + code + ".", fieldErrors: {} };
}
