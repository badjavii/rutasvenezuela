"use server";

import { decodeLandmarkKey } from "@/lib/landmark-key";
import { joinDuration } from "@/lib/duration";
import { submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";

// Acciones de muestra para V07: imitan las respuestas del gestor sin base de datos,
// para revisar cómo se ven los errores. La acción real llamará a la rutina con
// withActor y traducirá su error a FormState. En producción no hacen nada.

const TAKEN_NAME = "Caracas de los techos rojos";
const ROUTE_FIELDS = ["nombre", "preferencia", "visibilidad", "duracion_horas", "duracion_minutos", "mejor_horario", "dificultad"];
const ROUTES_WITH_JOURNEYS = ["Murales de Catia", "Domingo en el Parque del Este"];

function notInProduction(): FormState | null {
  if (process.env.NODE_ENV === "production") {
    return { status: "error", message: "No disponible.", fieldErrors: {} };
  }
  return null;
}

export async function saveSampleRoute(previous: FormState, formData: FormData): Promise<FormState> {
  const blocked = notInProduction();
  if (blocked !== null) {
    return blocked;
  }
  const fieldErrors: Record<string, string> = {};
  const name = String(formData.get("nombre") ?? "").trim();
  if (name === TAKEN_NAME) {
    fieldErrors.nombre = "Ya existe una ruta llamada «" + TAKEN_NAME + "» con origen en Libertador, Distrito Capital. Cambia el nombre.";
  }
  let landmarks = 0;
  for (const value of formData.getAll("hito")) {
    if (typeof value === "string" && decodeLandmarkKey(value) !== null) {
      landmarks += 1;
    }
  }
  if (landmarks < 2) {
    fieldErrors.hito = "Agrega al menos un hito de origen y uno de destino.";
  }
  const duration = joinDuration(String(formData.get("duracion_horas") ?? ""), String(formData.get("duracion_minutos") ?? ""));
  if (!duration.ok) {
    fieldErrors.duracion = "Escribe horas enteras y de 0 a 59 minutos.";
  }
  if (Object.keys(fieldErrors).length > 0) {
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: submittedValues(formData, ROUTE_FIELDS) };
  }
  return { status: "ok", message: "Muestra: la ruta no se guardó, porque la rutina todavía no existe.", fieldErrors: {} };
}

export async function deleteSampleRoute(previous: FormState, formData: FormData): Promise<FormState> {
  const blocked = notInProduction();
  if (blocked !== null) {
    return blocked;
  }
  const name = String(formData.get("ruta_nombre") ?? "");
  if (ROUTES_WITH_JOURNEYS.includes(name)) {
    return {
      status: "error",
      message: "La ruta tiene recorridos registrados y su historial se conserva. Si no quieres que otros la vean, pásala a privada desde Editar.",
      fieldErrors: {},
    };
  }
  return { status: "ok", message: "Muestra: no se eliminó nada.", fieldErrors: {} };
}
