"use server";
/**
 * @file guides.ts
 * @author Sebastián Armas
 * @brief Contratar un guía adscrito desde la pestaña Guías de V04 (VA-3).
 * @security La sesión se verifica en el servidor; el gestor resuelve el visitante y
 * comprueba que el guía esté adscrito a la ruta (RR-118).
 */
import { revalidatePath } from "next/cache";
import { formatDate } from "@/lib/format";
import { submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";
import { decodeGuideKey } from "@/lib/guide-key";
import { routeHref } from "@/lib/route-links";
import { getVerifiedSession } from "../db/verified-session";
import { hireGuide } from "../repositories/route-detail";

const ISO_DATE = /^[0-9]{4}-[0-9]{2}-[0-9]{2}$/;

function text(data: FormData, name: string): string {
  const value = data.get(name);
  if (typeof value !== "string") {
    return "";
  }
  return value.trim();
}

function errorCode(error: unknown): string {
  if (typeof error === "object" && error !== null && "code" in error && typeof error.code === "string") {
    return error.code;
  }
  return "";
}

function validRouteText(value: string): boolean {
  return value.length > 0 && value.length <= 100;
}

/**
 * Contrata al guía elegido para el día elegido. La ruta llega ligada por el servidor
 * (bind en la página), no desde campos del formulario.
 */
export async function hireGuideAction(state: string, municipality: string, name: string, _previous: FormState, data: FormData): Promise<FormState> {
  const session = await getVerifiedSession();
  if (session === null || session.role !== "rol_visitante") {
    return { status: "error", message: "No hay una sesión autorizada.", fieldErrors: {} };
  }
  if (!validRouteText(state) || !validRouteText(municipality) || !validRouteText(name)) {
    return { status: "error", message: "La ruta elegida no es válida.", fieldErrors: {} };
  }
  const values = submittedValues(data, ["guia", "fecha"]);
  const fieldErrors: Record<string, string> = {};
  const guide = decodeGuideKey(text(data, "guia"));
  if (guide === null) {
    fieldErrors.guia = "Elige uno de los guías adscritos a la ruta.";
  }
  const date = text(data, "fecha");
  if (!ISO_DATE.test(date)) {
    fieldErrors.fecha = "Elige la fecha del recorrido.";
  }
  if (guide === null || Object.keys(fieldErrors).length > 0) {
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: values };
  }
  const key = { state: state, municipality: municipality, name: name };
  try {
    const number = await hireGuide(session, key, guide, date);
    revalidatePath(routeHref(key) + "/guias");
    return {
      status: "ok",
      message: "Contrataste al guía RTN " + guide.rtn + " para el " + formatDate(date) + ". Contratación n.º " + number + ".",
      fieldErrors: {},
    };
  } catch (error) {
    const code = errorCode(error);
    let message = "No se pudo registrar la contratación. Inténtalo de nuevo.";
    if (code === "P0002") {
      message = "La ruta fija «" + name + "» ya no está disponible.";
    } else if (code === "23503") {
      message = "Ese guía ya no está registrado.";
    } else if (code === "23514") {
      message = "Ese guía no está adscrito a «" + name + "».";
    } else if (code === "22007" || code === "22008") {
      message = "La fecha no es válida.";
    }
    return { status: "error", message: message, fieldErrors: {}, values: values };
  }
}
