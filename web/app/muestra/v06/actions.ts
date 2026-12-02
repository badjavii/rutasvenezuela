"use server";

import type { FormState } from "@/lib/form-state";
import { decodeLandmarkKey } from "@/lib/landmark-key";

// Acciones de muestra de V06 (HU-21). Las reales llaman a las rutinas con withActor:
// el gestor pone la hora del paso y la de fin, y rechaza «completado» si falta algún
// hito (RR-115). En producción no hacen nada.

const UNAVAILABLE: FormState = { status: "error", message: "No disponible.", fieldErrors: {} };

function text(formData: FormData, field: string): string {
  const value = formData.get(field);
  if (typeof value === "string") {
    return value.trim();
  }
  return "";
}

export async function passSampleLandmark(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  const landmark = decodeLandmarkKey(text(formData, "hito"));
  if (landmark === null) {
    return { status: "error", message: "Ese hito no es de la ruta.", fieldErrors: {} };
  }
  return { status: "ok", message: "Muestra: el paso por " + landmark.name + " no se guardó, porque la rutina todavía no existe.", fieldErrors: {}, values: previous.values };
}

export async function finishSampleTrip(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  const status = text(formData, "estado");
  if (status === "completado") {
    return {
      status: "error",
      message: "No se puede completar: falta pasar por Panteón Nacional. Marca el paso o abandona el recorrido.",
      fieldErrors: {},
      values: previous.values,
    };
  }
  if (status === "abandonado") {
    return { status: "ok", message: "Muestra: el recorrido quedaría abandonado, pero no se guardó.", fieldErrors: {}, values: previous.values };
  }
  return { status: "error", message: "Elige terminar o abandonar.", fieldErrors: {} };
}
