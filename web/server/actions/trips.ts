"use server";
/**
 * @file trips.ts
 * @author Sebastián Armas
 * @brief Iniciar recorrido desde el detalle de ruta V04 (HU-21).
 * @security La sesión se verifica en el servidor; el gestor resuelve el visitante y
 * comprueba que pueda recorrer la ruta (RR-112).
 */
import { revalidatePath } from "next/cache";
import type { FormState } from "@/lib/form-state";
import { routeHref } from "@/lib/route-links";
import { getVerifiedSession } from "../db/verified-session";
import { startTrip } from "../repositories/route-detail";

function routeField(data: FormData, name: string): string | null {
  const value = data.get(name);
  if (typeof value !== "string" || value.length === 0 || value.length > 100) {
    return null;
  }
  return value;
}

function hasCode(error: unknown, code: string): boolean {
  return typeof error === "object" && error !== null && "code" in error && error.code === code;
}

/**
 * Crea el recorrido con el visitante de la sesión y la hora del gestor (criterio 1).
 * Una ruta que no existe o que el visitante no puede recorrer responde igual (criterio 2).
 */
export async function startTripAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await getVerifiedSession();
  if (session === null || session.role !== "rol_visitante") {
    return { status: "error", message: "No hay una sesión autorizada.", fieldErrors: {} };
  }
  const state = routeField(data, "ruta_estado");
  const municipality = routeField(data, "ruta_municipio");
  const name = routeField(data, "ruta_nombre");
  if (state === null || municipality === null || name === null) {
    return { status: "error", message: "La ruta elegida no es válida.", fieldErrors: {} };
  }
  try {
    const id = await startTrip(session, { state: state, municipality: municipality, name: name });
    revalidatePath(routeHref({ state: state, municipality: municipality, name: name }));
    return { status: "ok", message: "Iniciaste el recorrido n.º " + id + " de «" + name + "».", fieldErrors: {} };
  } catch (error) {
    if (hasCode(error, "P0002")) {
      return {
        status: "error",
        message: "No puedes iniciar «" + name + "». Solo puedes recorrer rutas fijas, rutas dinámicas públicas o tus propias rutas.",
        fieldErrors: {},
      };
    }
    return { status: "error", message: "No se pudo iniciar el recorrido. Inténtalo de nuevo.", fieldErrors: {} };
  }
}
