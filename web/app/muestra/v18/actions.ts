"use server";

import { parseDecimal } from "@/lib/decimal";
import { decodeGuideKey } from "@/lib/guide-key";
import { submittedLists, submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";

// Acciones de muestra para V18, pestaña Guías: imitan las respuestas del gestor sin base
// de datos. Las reales llamarán a las rutinas de HU-29 con withActor. En producción no
// hacen nada. La contraseña nunca se devuelve al formulario.

const UNAVAILABLE: FormState = { status: "error", message: "No disponible.", fieldErrors: {} };
const GUIDE_FIELDS = ["rtn", "licencia", "acreditacion", "anios", "tarifa"];
const GUIDE_LISTS = ["especialidad", "idioma", "municipio"];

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

export async function saveSampleGuide(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  const fieldErrors: Record<string, string> = {};
  const editing = text(formData, "guia_rtn") !== "";
  const sameKey = text(formData, "guia_rtn") === text(formData, "rtn") && text(formData, "guia_licencia") === text(formData, "licencia");
  if (text(formData, "rtn") === "0187-2214" && text(formData, "licencia") === "LIC-DC-5530" && !(editing && sameKey)) {
    fieldErrors.rtn = "Ya hay un guía con ese registro y esa licencia.";
  }
  if (!/^[0-9]+$/.test(text(formData, "anios"))) {
    fieldErrors.anios = "Escribe los años como un número entero, 0 o más.";
  }
  const rate = parseDecimal(text(formData, "tarifa"));
  if (rate === null || rate <= 0) {
    fieldErrors.tarifa = "La tarifa es mayor que cero, por ejemplo 320,00.";
  }
  if (formData.getAll("especialidad").length === 0) {
    fieldErrors.especialidad = "Agrega al menos una especialidad.";
  }
  if (formData.getAll("idioma").length === 0) {
    fieldErrors.idioma = "Agrega al menos un idioma.";
  }
  if (formData.getAll("municipio").length === 0) {
    fieldErrors.municipio = "Asigna al menos un municipio.";
  }
  if (!editing && text(formData, "contrasena") === "") {
    fieldErrors.contrasena = "Escribe la contraseña de su cuenta.";
  }
  if (Object.keys(fieldErrors).length > 0) {
    const values = { ...submittedValues(formData, GUIDE_FIELDS), ...submittedLists(formData, GUIDE_LISTS) };
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: values };
  }
  return { ...sampleOk("el guía no se guardó, porque la rutina todavía no existe."), values: previous.values };
}

export async function deleteSampleGuide(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  if (decodeGuideKey(text(formData, "guia")) === null) {
    return { status: "error", message: "No se reconoce el guía.", fieldErrors: {} };
  }
  return { ...sampleOk("no se eliminó nada."), values: previous.values };
}
