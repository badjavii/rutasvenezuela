"use server";

import { decodeSegmentKey } from "@/lib/segment-key";
import { parseDecimal } from "@/lib/decimal";
import { submittedLists, submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";

// Acciones de muestra para V16: imitan las respuestas del gestor sin base de datos.
// Las reales llamarán a las rutinas con withActor. En producción no hacen nada.

const UNAVAILABLE: FormState = { status: "error", message: "No disponible.", fieldErrors: {} };
const STOP_FIELDS = ["codigo", "nombre", "modalidad", "estado_parada", "tarifa", "frecuencia", "aforo", "adecuacion", "latitud", "longitud", "elevacion"];

function text(formData: FormData, field: string): string {
  const value = formData.get(field);
  if (typeof value === "string") {
    return value.trim();
  }
  return "";
}

function sampleOk(message: string): FormState {
  return { status: "ok", message: "Muestra: " + message, fieldErrors: {} };
}

export async function saveSampleRoad(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  const fieldErrors: Record<string, string> = {};
  if (text(formData, "nombre") === "Av. Urdaneta" && text(formData, "via_nombre") === "" && text(formData, "municipio") === "Libertador") {
    fieldErrors.nombre = "Ya existe «Av. Urdaneta» en Libertador, Distrito Capital. El mismo nombre se acepta en otro municipio.";
  }
  if (formData.getAll("modo").length === 0) {
    fieldErrors.modo = "Elige al menos un modo de recorrido.";
  }
  if (Object.keys(fieldErrors).length > 0) {
    const values = { ...submittedValues(formData, ["nombre", "estado", "municipio", "tipo", "terreno", "estado_via"]), ...submittedLists(formData, ["modo"]) };
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: values };
  }
  return { ...sampleOk("la vía no se guardó, porque la rutina todavía no existe."), values: previous.values };
}

export async function deleteSampleRoad(previous: FormState): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  return { ...sampleOk("no se eliminó nada."), values: previous.values };
}

export async function addSampleSegment(previous: FormState): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  return { ...sampleOk("el tramo no se agregó."), values: previous.values };
}

export async function saveSampleSegment(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  const own = decodeSegmentKey(text(formData, "tramo"));
  for (const value of formData.getAll("conexion")) {
    if (typeof value === "string" && own !== null && decodeSegmentKey(value) !== null && value === text(formData, "tramo")) {
      return { status: "error", message: "No se puede conectar el tramo " + own.number + " de " + own.road.name + " consigo mismo. Una conexión une dos tramos distintos.", fieldErrors: {} };
    }
  }
  return { ...sampleOk("el tramo no se guardó."), values: previous.values };
}

export async function deleteSampleSegment(previous: FormState): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  return { ...sampleOk("no se eliminó nada."), values: previous.values };
}

export async function saveSampleStop(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  const fieldErrors: Record<string, string> = {};
  if (text(formData, "codigo") === "MB-URD-03" && text(formData, "parada_codigo") !== "MB-URD-03") {
    fieldErrors.codigo = "Ese código ya es de la Parada Av. Urdaneta.";
  }
  if (parseDecimal(text(formData, "tarifa")) === null) {
    fieldErrors.tarifa = "Escribe la tarifa en bolívares, por ejemplo 3,50.";
  }
  const segment = decodeSegmentKey(text(formData, "tramo"));
  if (segment === null) {
    fieldErrors.tramo = "Elige la vía y el tramo de la parada.";
  } else if (segment.road.name === "Av. Baralt") {
    fieldErrors.tramo = "Av. Baralt tiene cierre total por mantenimiento. Elige una vía habilitada.";
  }
  if (Object.keys(fieldErrors).length > 0) {
    const values = { ...submittedValues(formData, STOP_FIELDS), ...submittedLists(formData, ["equipamiento"]) };
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: values };
  }
  return { ...sampleOk("la parada no se guardó, porque la rutina todavía no existe."), values: previous.values };
}

export async function deleteSampleStop(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  if (text(formData, "parada") === "MC-L1-08") {
    return { status: "error", message: "La usa la Ruta Fundacional de Caracas. Quítala de la secuencia de la ruta antes de eliminarla.", fieldErrors: {} };
  }
  return { ...sampleOk("no se eliminó nada."), values: previous.values };
}
