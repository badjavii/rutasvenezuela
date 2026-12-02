"use server";

import { joinDuration } from "@/lib/duration";
import { submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";
import { decodeRouteElement } from "@/lib/route-element";
import type { RouteElement } from "@/lib/route-element";

// Acciones de muestra para V17: imitan las respuestas del gestor sin base de datos.
// La acción real llamará a la rutina con withActor. En producción no hacen nada.

const ROUTE_FIELDS = ["nombre", "duracion_horas", "duracion_minutos", "mejor_horario", "dificultad"];

function text(formData: FormData, field: string): string {
  const value = formData.get(field);
  if (typeof value === "string") {
    return value.trim();
  }
  return "";
}

function elementsOf(formData: FormData): RouteElement[] {
  const elements: RouteElement[] = [];
  for (const value of formData.getAll("elemento")) {
    if (typeof value === "string") {
      const element = decodeRouteElement(value);
      if (element !== null) {
        elements.push(element);
      }
    }
  }
  return elements;
}

export async function saveSampleFixedRoute(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return { status: "error", message: "No disponible.", fieldErrors: {} };
  }
  const fieldErrors: Record<string, string> = {};
  if (text(formData, "nombre") === "Paseo Los Próceres" && text(formData, "ruta_nombre") !== "Paseo Los Próceres") {
    fieldErrors.nombre = "Ya existe «Paseo Los Próceres» con origen en Libertador, Distrito Capital. El mismo nombre se acepta con origen en otro municipio o estado.";
  }
  const elements = elementsOf(formData);
  if (elements.length < 2 || elements[0].kind !== "hito" || elements[elements.length - 1].kind !== "hito") {
    fieldErrors.elemento = "La ruta necesita un hito de origen y uno de destino: el primero y el último deben ser hitos.";
  }
  const duration = joinDuration(text(formData, "duracion_horas"), text(formData, "duracion_minutos"));
  if (!duration.ok || duration.minutes === null || duration.minutes === 0) {
    fieldErrors.duracion = "La ruta fija necesita una duración estimada mayor que cero.";
  }
  if (text(formData, "mejor_horario") === "") {
    fieldErrors.mejor_horario = "La ruta fija necesita su mejor horario de inicio.";
  }
  if (text(formData, "dificultad") === "") {
    fieldErrors.dificultad = "La ruta fija necesita su dificultad.";
  }
  if (Object.keys(fieldErrors).length > 0) {
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: submittedValues(formData, ROUTE_FIELDS) };
  }
  return { status: "ok", message: "Muestra: la ruta no se guardó, porque la rutina todavía no existe.", fieldErrors: {}, values: previous.values };
}

export async function deleteSampleFixedRoute(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return { status: "error", message: "No disponible.", fieldErrors: {} };
  }
  if (text(formData, "ruta_nombre") === "Ruta Fundacional de Caracas") {
    return {
      status: "error",
      message: "Tiene recorridos registrados, experiencias y contrataciones de guía. Las rutas con historial no se eliminan, para conservarlo.",
      fieldErrors: {},
    };
  }
  return { status: "ok", message: "Muestra: no se eliminó nada.", fieldErrors: {}, values: previous.values };
}
