"use server";
/**
 * @file my-routes.ts
 * @author Sebastián Armas
 * @brief Acciones de V07 · Mis rutas (HU-25.1, HU-25.3 y HU-25.4).
 * @security La sesión se verifica en el servidor; el gestor resuelve el visitante con
 * fn_visitante_actual, solo toca sus rutas y vuelve a exigir RR-34, RR-106, RR-109 y
 * RR-111.
 */
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import type { TransportPreference, Visibility } from "@/components/views/my-routes/route-editor";
import { joinDuration } from "@/lib/duration";
import { submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";
import { decodeLandmarkKey } from "@/lib/landmark-key";
import type { LandmarkKey } from "@/lib/landmark-key";
import { routeEditHref } from "@/lib/route-links";
import type { RouteKey } from "@/lib/route-links";
import { getVerifiedSession } from "../db/verified-session";
import type { Session } from "../db/session";
import { deleteMyRoute, saveMyRoute } from "../repositories/my-routes";

const MY_ROUTES = "/mis-rutas";
const ROUTE_FIELDS = ["nombre", "preferencia", "visibilidad", "duracion_horas", "duracion_minutos", "mejor_horario", "dificultad"];
// ck_ruta_dinamica_preferencia, ck_ruta_dinamica_visibilidad y ck_ruta_turistica_nivel_dificultad.
const TRANSPORTS: TransportPreference[] = ["a pie", "bicicleta", "transporte público", "vehículo adaptado"];
const VISIBILITIES: Visibility[] = ["privada", "pública"];
const DIFFICULTIES = ["baja", "media", "alta"];
const ENDS_MESSAGE = "Agrega al menos un hito de origen y uno de destino.";
const NO_SESSION: FormState = { status: "error", message: "No hay una sesión autorizada para esta operación.", fieldErrors: {} };

async function visitorSession(): Promise<Session | null> {
  const session = await getVerifiedSession();
  if (session === null || session.role !== "rol_visitante") {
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

function errorField(error: unknown, name: string): string {
  if (typeof error === "object" && error !== null && name in error) {
    const value = (error as Record<string, unknown>)[name];
    if (typeof value === "string") {
      return value;
    }
  }
  return "";
}

function validKeyPart(value: string): boolean {
  return value !== "" && value.length <= 100;
}

// Clave actual de la ruta que se edita o se elimina; sin ella se registra una nueva.
function routeKey(data: FormData): RouteKey | null {
  const state = text(data, "ruta_estado");
  const municipality = text(data, "ruta_municipio");
  const name = text(data, "ruta_nombre");
  if (!validKeyPart(state) || !validKeyPart(municipality) || !validKeyPart(name)) {
    return null;
  }
  return { state: state, municipality: municipality, name: name };
}

function landmarksOf(data: FormData): LandmarkKey[] | null {
  const found: LandmarkKey[] = [];
  for (const value of data.getAll("hito")) {
    if (typeof value !== "string") {
      return null;
    }
    const landmark = decodeLandmarkKey(value);
    if (landmark === null) {
      return null;
    }
    found.push(landmark);
  }
  return found;
}

function transportOf(value: string): TransportPreference | null {
  for (const transport of TRANSPORTS) {
    if (transport === value) {
      return transport;
    }
  }
  return null;
}

function visibilityOf(value: string): Visibility | null {
  for (const visibility of VISIBILITIES) {
    if (visibility === value) {
      return visibility;
    }
  }
  return null;
}

function optional(value: string): string | null {
  if (value === "") {
    return null;
  }
  return value;
}

// Mensaje de cada regla que el gestor vuelve a exigir, por su código y su restricción.
function databaseErrors(error: unknown, key: RouteKey): FormState {
  const code = errorField(error, "code");
  const detail = errorField(error, "message");
  const constraint = errorField(error, "constraint");
  const fieldErrors: Record<string, string> = {};
  let message = "No se pudo guardar la ruta. Inténtalo de nuevo.";
  if (code === "23505" && constraint === "pk_ruta_turistica") {
    fieldErrors.nombre = "Ya existe una ruta llamada «" + key.name + "» con origen en " + key.municipality + ", " + key.state + ". Cambia el nombre.";
  } else if (code === "23505") {
    fieldErrors.hito = "Un hito no se repite en la ruta.";
  } else if (code === "23503") {
    fieldErrors.hito = "Un hito elegido ya no existe. Vuelve a cargar la página.";
  } else if (constraint === "ck_ruta_turistica_duracion") {
    fieldErrors.duracion = "La duración debe ser mayor que cero.";
  } else if (code === "23514" && detail.startsWith("RR-111")) {
    fieldErrors.hito = "El hito de origen debe estar en el municipio de la ruta.";
  } else if (code === "23514" || code === "22023") {
    fieldErrors.hito = ENDS_MESSAGE;
  } else if (code === "P0002") {
    message = "La ruta ya no existe en tu lista. Vuelve a Mis rutas.";
  }
  if (Object.keys(fieldErrors).length > 0) {
    message = "Revisa los campos marcados.";
  }
  return { status: "error", message: message, fieldErrors: fieldErrors };
}

/**
 * Registra o modifica una ruta dinámica del visitante con sus hitos en orden, y lleva a
 * su edición (HU-25.1 y HU-25.3).
 */
export async function saveMyRouteAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await visitorSession();
  if (session === null) {
    return NO_SESSION;
  }
  const values = submittedValues(data, ROUTE_FIELDS);
  const fieldErrors: Record<string, string> = {};
  const name = text(data, "nombre");
  if (!validKeyPart(name)) {
    fieldErrors.nombre = "Escribe el nombre de la ruta, hasta 100 caracteres.";
  }
  const landmarks = landmarksOf(data);
  if (landmarks === null || landmarks.length < 2) {
    fieldErrors.hito = ENDS_MESSAGE;
  }
  const transport = transportOf(text(data, "preferencia"));
  if (transport === null) {
    fieldErrors.preferencia = "Elige una preferencia de transporte.";
  }
  const visibility = visibilityOf(text(data, "visibilidad"));
  if (visibility === null) {
    fieldErrors.visibilidad = "Elige si la ruta es privada o pública.";
  }
  const duration = joinDuration(text(data, "duracion_horas"), text(data, "duracion_minutos"));
  let minutes: number | null = null;
  if (duration.ok) {
    minutes = duration.minutes;
  }
  if (!duration.ok || minutes === 0) {
    fieldErrors.duracion = "Si indicas la duración, escribe horas enteras y de 0 a 59 minutos, más de cero en total.";
  }
  const bestStart = optional(text(data, "mejor_horario"));
  if (bestStart !== null && !/^([01][0-9]|2[0-3]):[0-5][0-9]$/.test(bestStart)) {
    fieldErrors.mejor_horario = "Escribe la hora como 08:30.";
  }
  const difficulty = optional(text(data, "dificultad"));
  if (difficulty !== null && !DIFFICULTIES.includes(difficulty)) {
    fieldErrors.dificultad = "Elige la dificultad de la lista.";
  }
  if (Object.keys(fieldErrors).length > 0 || landmarks === null || transport === null || visibility === null) {
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: values };
  }
  const origin = landmarks[0];
  let saved: RouteKey;
  try {
    saved = await saveMyRoute(session, routeKey(data), {
      name: name, landmarks: landmarks, transport: transport, visibility: visibility,
      durationMinutes: minutes, bestStart: bestStart, difficulty: difficulty,
    });
  } catch (error) {
    return { ...databaseErrors(error, { state: origin.state, municipality: origin.municipality, name: name }), values: values };
  }
  revalidatePath(MY_ROUTES);
  redirect(routeEditHref(MY_ROUTES, saved));
}

// Qué historial impide eliminar la ruta, según la clave foránea que lo protege.
function historyOf(constraint: string): string {
  if (constraint === "fk_sobre_ruta_turistica") {
    return "recorridos registrados";
  }
  if (constraint.startsWith("fk_transcurre")) {
    return "experiencias";
  }
  if (constraint.startsWith("fk_evalua")) {
    return "evaluaciones";
  }
  return "registros asociados";
}

/** Elimina una ruta propia sin historial (HU-25.4). */
export async function deleteMyRouteAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await visitorSession();
  if (session === null) {
    return NO_SESSION;
  }
  const key = routeKey(data);
  if (key === null) {
    return { status: "error", message: "La ruta elegida no es válida.", fieldErrors: {} };
  }
  try {
    await deleteMyRoute(session, key);
  } catch (error) {
    const code = errorField(error, "code");
    let message = "No se pudo eliminar la ruta. Inténtalo de nuevo.";
    if (code === "23503" || code === "23001") {
      message = "«" + key.name + "» no se elimina porque tiene " + historyOf(errorField(error, "constraint")) +
        " y su historial se conserva. Si no quieres que otros la vean, pásala a privada desde Editar.";
    } else if (code === "P0002") {
      message = "La ruta ya no existe en tu lista.";
    }
    return { status: "error", message: message, fieldErrors: {} };
  }
  revalidatePath(MY_ROUTES);
  return { status: "ok", message: "Se eliminó «" + key.name + "» con sus hitos.", fieldErrors: {} };
}
