"use server";
/**
 * @file trips.ts
 * @author Sebastián Armas
 * @brief Acciones de recorrido (HU-21): iniciar desde V04, marcar pasos y terminar en V06.
 * @security La sesión se verifica en el servidor; el gestor resuelve el visitante,
 * comprueba que pueda recorrer la ruta (RR-112) y que el recorrido sea suyo.
 */
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import type { FormState } from "@/lib/form-state";
import { decodeLandmarkKey } from "@/lib/landmark-key";
import type { LandmarkKey } from "@/lib/landmark-key";
import { routeHref } from "@/lib/route-links";
import { getVerifiedSession } from "../db/verified-session";
import type { Session } from "../db/session";
import { startTrip } from "../repositories/route-detail";
import { finishTrip, passLandmark } from "../repositories/trips";

const MY_TRIPS = "/mis-recorridos";

function routeField(data: FormData, name: string): string | null {
  const value = data.get(name);
  if (typeof value !== "string" || value.length === 0 || value.length > 100) {
    return null;
  }
  return value;
}

function errorCode(error: unknown): string {
  if (typeof error === "object" && error !== null && "code" in error && typeof error.code === "string") {
    return error.code;
  }
  return "";
}

async function visitorSession(): Promise<Session | null> {
  const session = await getVerifiedSession();
  if (session === null || session.role !== "rol_visitante") {
    return null;
  }
  return session;
}

const NO_SESSION: FormState = { status: "error", message: "No hay una sesión autorizada.", fieldErrors: {} };

function tripId(data: FormData): number | null {
  const value = data.get("recorrido");
  if (typeof value !== "string" || !/^[1-9][0-9]{0,9}$/.test(value)) {
    return null;
  }
  const id = Number(value);
  if (id > 2147483647) {
    return null;
  }
  return id;
}

/**
 * Crea el recorrido con el visitante de la sesión y la hora del gestor, y lleva a Mis
 * recorridos (criterio 1). Una ruta que no existe o que el visitante no puede recorrer
 * responde igual (criterio 2).
 */
export async function startTripAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await visitorSession();
  if (session === null) {
    return NO_SESSION;
  }
  const state = routeField(data, "ruta_estado");
  const municipality = routeField(data, "ruta_municipio");
  const name = routeField(data, "ruta_nombre");
  if (state === null || municipality === null || name === null) {
    return { status: "error", message: "La ruta elegida no es válida.", fieldErrors: {} };
  }
  try {
    await startTrip(session, { state: state, municipality: municipality, name: name });
  } catch (error) {
    if (errorCode(error) === "P0002") {
      return {
        status: "error",
        message: "No puedes iniciar «" + name + "». Solo puedes recorrer rutas fijas, rutas dinámicas públicas o tus propias rutas.",
        fieldErrors: {},
      };
    }
    return { status: "error", message: "No se pudo iniciar el recorrido. Inténtalo de nuevo.", fieldErrors: {} };
  }
  revalidatePath(routeHref({ state: state, municipality: municipality, name: name }));
  revalidatePath(MY_TRIPS);
  redirect(MY_TRIPS);
}

/** Registra el paso por un hito de la ruta del recorrido en curso (criterio 3). */
export async function passLandmarkAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await visitorSession();
  if (session === null) {
    return NO_SESSION;
  }
  const id = tripId(data);
  const hito = data.get("hito");
  let landmark: LandmarkKey | null = null;
  if (typeof hito === "string") {
    landmark = decodeLandmarkKey(hito);
  }
  if (id === null || landmark === null) {
    return { status: "error", message: "Ese hito no es de la ruta.", fieldErrors: {} };
  }
  try {
    await passLandmark(session, id, landmark);
  } catch (error) {
    const code = errorCode(error);
    let message = "No se pudo registrar el paso. Inténtalo de nuevo.";
    if (code === "P0002") {
      message = "No tienes un recorrido con el número " + id + ".";
    } else if (code === "55000") {
      message = "El recorrido n.º " + id + " ya terminó.";
    } else if (code === "23505") {
      message = "Ya pasaste por " + landmark.name + " en este recorrido.";
    } else if (code === "23514") {
      message = landmark.name + " no es un hito de la ruta.";
    }
    return { status: "error", message: message, fieldErrors: {} };
  }
  revalidatePath(MY_TRIPS);
  return { status: "ok", message: "Pasaste por " + landmark.name + ".", fieldErrors: {} };
}

/** Termina el recorrido como completado o abandonado (criterio 4; RR-113 y RR-115). */
export async function finishTripAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await visitorSession();
  if (session === null) {
    return NO_SESSION;
  }
  const id = tripId(data);
  const status = data.get("estado");
  if (id === null || (status !== "completado" && status !== "abandonado")) {
    return { status: "error", message: "Elige terminar o abandonar.", fieldErrors: {} };
  }
  try {
    await finishTrip(session, id, status);
  } catch (error) {
    const code = errorCode(error);
    let message = "No se pudo terminar el recorrido. Inténtalo de nuevo.";
    if (code === "P0002") {
      message = "No tienes un recorrido con el número " + id + ".";
    } else if (code === "55000") {
      message = "El recorrido n.º " + id + " ya terminó.";
    } else if (code === "23514") {
      message = "No se puede completar: falta pasar por algún hito. Marca el paso o abandona el recorrido.";
    }
    return { status: "error", message: message, fieldErrors: {} };
  }
  revalidatePath(MY_TRIPS);
  let done = "Recorrido n.º " + id + " completado.";
  if (status === "abandonado") {
    done = "Recorrido n.º " + id + " abandonado. Queda en tu historial.";
  }
  return { status: "ok", message: done, fieldErrors: {} };
}
