"use server";
/**
 * @file fixed-routes.ts
 * @author Sebastián Armas
 * @brief Acciones de V17 · Rutas fijas (HU-17.1, HU-17.3, HU-17.4 y HU-28).
 * @security La sesión se verifica en el servidor; el gestor comprueba que la cuenta sea
 * de un administrador y vuelve a exigir RR-34, RR-107 a RR-111 y RR-117.
 */
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { joinDuration } from "@/lib/duration";
import { submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";
import { decodeGuideKey } from "@/lib/guide-key";
import type { GuideKey } from "@/lib/guide-key";
import { decodeRouteElement } from "@/lib/route-element";
import type { RouteElement } from "@/lib/route-element";
import { routeEditHref } from "@/lib/route-links";
import type { RouteKey } from "@/lib/route-links";
import { getVerifiedSession } from "../db/verified-session";
import type { Session } from "../db/session";
import { deleteFixedRoute, saveFixedRoute } from "../repositories/fixed-routes";

const ADMIN_ROUTES = "/admin/rutas";
const ROUTE_FIELDS = ["nombre", "duracion_horas", "duracion_minutos", "mejor_horario", "dificultad"];
const DIFFICULTIES = ["baja", "media", "alta"];
const NO_SESSION: FormState = { status: "error", message: "No hay una sesión autorizada para esta operación.", fieldErrors: {} };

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

function errorField(error: unknown, name: string): string {
  if (typeof error === "object" && error !== null && name in error) {
    const value = (error as Record<string, unknown>)[name];
    if (typeof value === "string") {
      return value;
    }
  }
  return "";
}

// Clave actual de la ruta que se edita; sin ella se registra una nueva.
function previousKey(data: FormData): RouteKey | null {
  const state = text(data, "ruta_estado");
  const municipality = text(data, "ruta_municipio");
  const name = text(data, "ruta_nombre");
  if (state === "" || municipality === "" || name === "" || state.length > 100 || municipality.length > 100 || name.length > 100) {
    return null;
  }
  return { state: state, municipality: municipality, name: name };
}

function elementsOf(data: FormData): RouteElement[] | null {
  const elements: RouteElement[] = [];
  for (const value of data.getAll("elemento")) {
    if (typeof value !== "string") {
      return null;
    }
    const element = decodeRouteElement(value);
    if (element === null) {
      return null;
    }
    elements.push(element);
  }
  return elements;
}

function guidesOf(data: FormData): GuideKey[] | null {
  const guides: GuideKey[] = [];
  for (const value of data.getAll("guia")) {
    if (typeof value !== "string") {
      return null;
    }
    const guide = decodeGuideKey(value);
    if (guide === null) {
      return null;
    }
    guides.push(guide);
  }
  return guides;
}

const ENDS_MESSAGE = "La ruta necesita un hito de origen y uno de destino: el primero y el último deben ser hitos.";

// Mensaje de cada regla que el gestor vuelve a exigir, por su código y su RR.
function databaseErrors(error: unknown, name: string, origin: RouteKey): FormState {
  const code = errorField(error, "code");
  const detail = errorField(error, "message");
  const constraint = errorField(error, "constraint");
  const fieldErrors: Record<string, string> = {};
  let message = "No se pudo guardar la ruta. Inténtalo de nuevo.";
  if (code === "23505" && constraint === "pk_ruta_turistica") {
    fieldErrors.nombre = "Ya existe «" + name + "» con origen en " + origin.municipality + ", " + origin.state +
      ". El mismo nombre se acepta con origen en otro municipio o estado.";
  } else if (code === "23505") {
    fieldErrors.elemento = "Un hito o una parada no se repite en la secuencia.";
  } else if (code === "23503") {
    fieldErrors.elemento = "Un elemento de la secuencia ya no existe. Vuelve a cargar la página.";
  } else if (code === "23514" && detail.startsWith("RR-117")) {
    fieldErrors.guia = "Un guía elegido no trabaja en " + origin.municipality + ", " + origin.state + ", la zona de la ruta.";
  } else if (code === "23514" && detail.startsWith("RR-110")) {
    fieldErrors.elemento = "Cada parada debe ir entre dos hitos.";
  } else if (code === "23514" && detail.startsWith("RR-111")) {
    fieldErrors.elemento = "El hito de origen debe estar en el municipio de la ruta.";
  } else if (code === "23514" || code === "22023") {
    fieldErrors.elemento = ENDS_MESSAGE;
  } else if (code === "P0002") {
    message = "La ruta ya no existe. Vuelve a la lista.";
  }
  if (Object.keys(fieldErrors).length > 0) {
    message = "Revisa los campos marcados.";
  }
  return { status: "error", message: message, fieldErrors: fieldErrors };
}

/**
 * Registra o modifica una ruta fija con su secuencia, sus datos y sus guías adscritos, y
 * lleva a su edición (HU-17.1, HU-17.3 y HU-28).
 */
export async function saveFixedRouteAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const values = submittedValues(data, ROUTE_FIELDS);
  const fieldErrors: Record<string, string> = {};
  const name = text(data, "nombre");
  if (name === "" || name.length > 100) {
    fieldErrors.nombre = "Escribe el nombre de la ruta, hasta 100 caracteres.";
  }
  const duration = joinDuration(text(data, "duracion_horas"), text(data, "duracion_minutos"));
  let minutes = 0;
  if (duration.ok && duration.minutes !== null) {
    minutes = duration.minutes;
  }
  if (minutes <= 0) {
    fieldErrors.duracion = "La ruta fija necesita una duración estimada mayor que cero.";
  }
  const bestStart = text(data, "mejor_horario");
  if (!/^([01][0-9]|2[0-3]):[0-5][0-9]$/.test(bestStart)) {
    fieldErrors.mejor_horario = "La ruta fija necesita su mejor horario de inicio.";
  }
  const difficulty = text(data, "dificultad");
  if (!DIFFICULTIES.includes(difficulty)) {
    fieldErrors.dificultad = "La ruta fija necesita su dificultad.";
  }
  const elements = elementsOf(data);
  if (elements === null || elements.length < 2 || elements[0].kind !== "hito" || elements[elements.length - 1].kind !== "hito") {
    fieldErrors.elemento = ENDS_MESSAGE;
  }
  const guides = guidesOf(data);
  if (guides === null) {
    fieldErrors.guia = "Elige guías de la lista.";
  }
  if (Object.keys(fieldErrors).length > 0 || elements === null || guides === null || elements[0].kind !== "hito") {
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: values };
  }
  const origin = elements[0].landmark;
  const previous = previousKey(data);
  let saved: RouteKey;
  try {
    saved = await saveFixedRoute(session, previous, {
      name: name, durationMinutes: minutes, bestStart: bestStart, difficulty: difficulty, elements: elements, guides: guides,
    });
  } catch (error) {
    return { ...databaseErrors(error, name, { state: origin.state, municipality: origin.municipality, name: name }), values: values };
  }
  revalidatePath(ADMIN_ROUTES);
  redirect(routeEditHref(ADMIN_ROUTES, saved));
}

// Qué historial impide eliminar la ruta, según la clave foránea que lo protege.
function historyOf(constraint: string): string {
  if (constraint === "fk_sobre_ruta_turistica") {
    return "recorridos";
  }
  if (constraint.startsWith("fk_transcurre")) {
    return "experiencias";
  }
  if (constraint.startsWith("fk_contrata_ruta")) {
    return "contrataciones de guía";
  }
  if (constraint.startsWith("fk_evalua_ruta")) {
    return "evaluaciones";
  }
  return "registros asociados";
}

/** Elimina una ruta fija sin historial y vuelve a la lista (HU-17.4). */
export async function deleteFixedRouteAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const key = previousKey(data);
  if (key === null) {
    return { status: "error", message: "La ruta elegida no es válida.", fieldErrors: {} };
  }
  try {
    await deleteFixedRoute(session, key);
  } catch (error) {
    const code = errorField(error, "code");
    let message = "No se pudo eliminar la ruta. Inténtalo de nuevo.";
    if (code === "23503" || code === "23001") {
      message = "«" + key.name + "» no se elimina porque tiene " + historyOf(errorField(error, "constraint")) +
        ". Las rutas con historial se conservan.";
    } else if (code === "P0002") {
      message = "La ruta ya no existe.";
    }
    return { status: "error", message: message, fieldErrors: {} };
  }
  revalidatePath(ADMIN_ROUTES);
  redirect(ADMIN_ROUTES);
}
