"use server";
/**
 * @file roads.ts
 * @author Sebastián Armas
 * @brief Acciones de V16 · Vías (HU-15.1, HU-15.3 y HU-15.4) y Tramos y conexiones (HU-35).
 * @security La sesión se verifica en el servidor; el gestor comprueba que la cuenta sea
 * de un administrador y vuelve a exigir RR-29, RR-30 y las claves de la red.
 */
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { ROAD_STATUSES, ROAD_TYPES, TRAVEL_MODES } from "@/lib/catalog-values";
import { submittedLists, submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";
import { decodeRoadKey, decodeSegmentKey, encodeRoadKey } from "@/lib/segment-key";
import type { RoadKey, SegmentKey } from "@/lib/segment-key";
import { getVerifiedSession } from "../db/verified-session";
import type { Session } from "../db/session";
import { addSegment, deleteRoad, deleteSegment, saveRoad, saveSegment } from "../repositories/roads";

const ROADS = "/admin/vias";
const SEGMENTS = "/admin/vias/tramos";
const ROAD_FIELDS = ["nombre", "estado", "municipio", "tipo", "terreno", "estado_via"];
const NO_SESSION: FormState = { status: "error", message: "No hay una sesión autorizada para esta operación.", fieldErrors: {} };
const MODES_MESSAGE = "Elige al menos un modo de recorrido.";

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

function done(message: string): FormState {
  return { status: "ok", message: message, fieldErrors: {} };
}

function validName(value: string): boolean {
  return value !== "" && value.length <= 100;
}

// Clave actual de la vía que se edita; sin ella se registra una nueva.
function previousRoad(data: FormData): RoadKey | null {
  const state = text(data, "via_estado");
  const municipality = text(data, "via_municipio");
  const name = text(data, "via_nombre");
  if (!validName(state) || !validName(municipality) || !validName(name)) {
    return null;
  }
  return { state: state, municipality: municipality, name: name };
}

// Qué conserva una vía o un tramo, según la clave foránea que lo impidió (sp_eliminar_via
// y sp_eliminar_tramo nombran la restricción).
function dependents(error: unknown): string {
  const constraint = errorField(error, "constraint");
  if (constraint === "fk_esta_en_tramo") {
    return "paradas";
  }
  if (constraint === "fk_afecta_tramo_tramo") {
    return "incidencias";
  }
  if (constraint === "fk_se_ubica_en_tramo") {
    return "hitos";
  }
  return "registros asociados";
}

function isDependency(code: string): boolean {
  return code === "23503" || code === "23001";
}

function roadErrors(error: unknown, road: RoadKey): FormState {
  const code = errorField(error, "code");
  const fieldErrors: Record<string, string> = {};
  let message = "No se pudo guardar la vía. Inténtalo de nuevo.";
  if (code === "23505") {
    fieldErrors.nombre = "Ya existe «" + road.name + "» en " + road.municipality + ", " + road.state +
      ". El mismo nombre se acepta en otro municipio.";
  } else if (code === "23514" && errorField(error, "message").startsWith("RR-30")) {
    fieldErrors.modo = MODES_MESSAGE;
  } else if (code === "23503") {
    message = "El municipio " + road.municipality + " de " + road.state + " ya no existe. Elige otro.";
  } else if (code === "P0002") {
    message = "La vía ya no existe. Vuelve a la lista.";
  }
  if (Object.keys(fieldErrors).length > 0) {
    message = "Revisa los campos marcados.";
  }
  return { status: "error", message: message, fieldErrors: fieldErrors };
}

/**
 * Registra o modifica una vía con su municipio, tipo, modos, terreno y estado, y lleva a
 * su edición (HU-15.1 y HU-15.3).
 */
export async function saveRoadAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const values = { ...submittedValues(data, ROAD_FIELDS), ...submittedLists(data, ["modo"]) };
  const road = { state: text(data, "estado"), municipality: text(data, "municipio"), name: text(data, "nombre") };
  const type = text(data, "tipo");
  const terrain = text(data, "terreno");
  const status = text(data, "estado_via");
  const modes = texts(data, "modo");
  const fieldErrors: Record<string, string> = {};
  if (!validName(road.name)) {
    fieldErrors.nombre = "Escribe el nombre de la vía.";
  }
  if (!validName(road.state) || !validName(road.municipality)) {
    fieldErrors.municipio = "Elige el estado y el municipio de la vía.";
  }
  if (!ROAD_TYPES.includes(type)) {
    fieldErrors.tipo = "Elige el tipo de vía.";
  }
  if (!validName(terrain)) {
    fieldErrors.terreno = "Describe las condiciones del terreno.";
  }
  if (!ROAD_STATUSES.includes(status)) {
    fieldErrors.estado_via = "Elige el estado de la vía.";
  }
  let validModes = modes.length > 0;
  for (const mode of modes) {
    if (!TRAVEL_MODES.includes(mode)) {
      validModes = false;
    }
  }
  if (!validModes) {
    fieldErrors.modo = MODES_MESSAGE;
  }
  if (Object.keys(fieldErrors).length > 0) {
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: values };
  }
  try {
    await saveRoad(session, previousRoad(data), { key: road, type: type, terrain: terrain, status: status, modes: modes });
  } catch (error) {
    return { ...roadErrors(error, road), values: values };
  }
  revalidatePath(ROADS);
  revalidatePath(SEGMENTS);
  redirect(ROADS + "?" + new URLSearchParams({ editar: encodeRoadKey(road) }).toString());
}

/** Elimina una vía con sus tramos, salvo que algo dependa de ellos (HU-15.4). */
export async function deleteRoadAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const road = decodeRoadKey(text(data, "via"));
  if (road === null) {
    return failed("La vía elegida no es válida.");
  }
  try {
    await deleteRoad(session, road);
  } catch (error) {
    const code = errorField(error, "code");
    if (isDependency(code)) {
      return failed("«" + road.name + "» no se elimina porque tiene " + dependents(error) + " en sus tramos.");
    }
    if (code === "P0002") {
      return failed("«" + road.name + "» ya no existe.");
    }
    return failed("No se pudo eliminar la vía. Inténtalo de nuevo.");
  }
  revalidatePath(ROADS);
  revalidatePath(SEGMENTS);
  return done("Se eliminó «" + road.name + "» con sus tramos.");
}

/** Agrega un tramo al final de la vía elegida (HU-35.1). */
export async function addSegmentAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const road = decodeRoadKey(text(data, "via"));
  if (road === null) {
    return failed("La vía elegida no es válida.");
  }
  let number = 0;
  try {
    number = await addSegment(session, road);
  } catch (error) {
    if (errorField(error, "code") === "P0002") {
      return failed("«" + road.name + "» ya no existe.");
    }
    return failed("No se pudo agregar el tramo. Inténtalo de nuevo.");
  }
  revalidatePath(ROADS);
  revalidatePath(SEGMENTS);
  return done("Se agregó el tramo " + number + " a " + road.name + ".");
}

function segmentName(segment: SegmentKey): string {
  return "el tramo " + segment.number + " de " + segment.road.name;
}

function sameSegment(first: SegmentKey, second: SegmentKey): boolean {
  return first.number === second.number && first.road.state === second.road.state &&
    first.road.municipality === second.road.municipality && first.road.name === second.road.name;
}

/** Guarda si el tramo tiene escalinata o desnivel, y con qué tramos se conecta (HU-35.3). */
export async function saveSegmentAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const segment = decodeSegmentKey(text(data, "tramo"));
  if (segment === null) {
    return failed("El tramo elegido no es válido.");
  }
  const values = submittedLists(data, ["desnivel", "escalinata", "conexion"]);
  const connections: SegmentKey[] = [];
  for (const value of texts(data, "conexion")) {
    const linked = decodeSegmentKey(value);
    if (linked === null) {
      return { ...failed("Un tramo elegido no es válido. Vuelve a cargar la página."), values: values };
    }
    if (sameSegment(linked, segment)) {
      return {
        ...failed("No se puede conectar " + segmentName(segment) + " consigo mismo. Una conexión une dos tramos distintos."),
        values: values,
      };
    }
    connections.push(linked);
  }
  const input = { hasStairs: text(data, "escalinata") === "si", hasSlope: text(data, "desnivel") === "si", connections: connections };
  try {
    await saveSegment(session, segment, input);
  } catch (error) {
    const code = errorField(error, "code");
    let message = "No se pudo guardar el tramo. Inténtalo de nuevo.";
    if (code === "23514") {
      message = "No se puede conectar " + segmentName(segment) + " consigo mismo. Una conexión une dos tramos distintos.";
    } else if (code === "23503") {
      message = "Un tramo elegido ya no existe. Vuelve a cargar la página.";
    } else if (code === "P0002") {
      message = "El tramo " + segment.number + " de " + segment.road.name + " ya no existe.";
    }
    return { ...failed(message), values: values };
  }
  revalidatePath(SEGMENTS);
  return done("Se guardó " + segmentName(segment) + ".");
}

/** Elimina un tramo con sus conexiones, salvo que algo dependa de él o sea el último (HU-35.4). */
export async function deleteSegmentAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const segment = decodeSegmentKey(text(data, "tramo"));
  if (segment === null) {
    return failed("El tramo elegido no es válido.");
  }
  try {
    await deleteSegment(session, segment);
  } catch (error) {
    const code = errorField(error, "code");
    if (code === "23514") {
      return failed(segment.road.name + " debe tener al menos un tramo. Para quitarlo, elimina la vía.");
    }
    if (isDependency(code)) {
      return failed("El tramo " + segment.number + " de " + segment.road.name + " no se elimina porque tiene " + dependents(error) + ".");
    }
    if (code === "P0002") {
      return failed("El tramo " + segment.number + " de " + segment.road.name + " ya no existe.");
    }
    return failed("No se pudo eliminar el tramo. Inténtalo de nuevo.");
  }
  revalidatePath(ROADS);
  revalidatePath(SEGMENTS);
  return done("Se eliminó " + segmentName(segment) + " con sus conexiones.");
}
