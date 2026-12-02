"use server";

import { redirect } from "next/navigation";
import { formatDate } from "@/lib/format";
import { submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";
import { decodeGuideKey } from "@/lib/guide-key";

// Acción de muestra para contratar un guía en V04 (VA-3). La real llamará a la rutina
// con withActor; el gestor genera el número y comprueba la adscripción (RR-118). En
// producción no hace nada.

const UNAVAILABLE: FormState = { status: "error", message: "No disponible.", fieldErrors: {} };

function text(formData: FormData, field: string): string {
  const value = formData.get(field);
  if (typeof value === "string") {
    return value.trim();
  }
  return "";
}

export async function hireSampleGuide(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  const fieldErrors: Record<string, string> = {};
  const guide = decodeGuideKey(text(formData, "guia"));
  if (guide === null) {
    fieldErrors.guia = "Elige uno de los guías adscritos a la ruta.";
  }
  const date = text(formData, "fecha");
  if (!/^[0-9]{4}-[0-9]{2}-[0-9]{2}$/.test(date)) {
    fieldErrors.fecha = "Elige la fecha del recorrido.";
  }
  if (guide === null || Object.keys(fieldErrors).length > 0) {
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: submittedValues(formData, ["guia", "fecha"]) };
  }
  return {
    status: "ok",
    message: "Muestra: la contratación con el guía RTN " + guide.rtn + " para el " + formatDate(date) + " no se guardó, porque la rutina todavía no existe.",
    fieldErrors: {},
    values: previous.values,
  };
}

// Iniciar recorrido (HU-21). La muestra rechaza «Mi Pastora», una ruta dinámica privada
// de otro visitante (criterio 2); cualquier otra lleva a la muestra de V06.
export async function startSampleTrip(previous: FormState, formData: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return UNAVAILABLE;
  }
  const name = text(formData, "ruta_nombre");
  if (name === "Mi Pastora") {
    return {
      status: "error",
      message: "No puedes iniciar «Mi Pastora»: es una ruta dinámica privada de otro visitante. Solo puedes recorrer rutas fijas, rutas dinámicas públicas o tus propias rutas.",
      fieldErrors: {},
      values: previous.values,
    };
  }
  redirect("/muestra/v06");
}
