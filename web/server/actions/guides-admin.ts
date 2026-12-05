"use server";
/**
 * @file guides-admin.ts
 * @author Sebastián Armas
 * @brief Acciones de V18 · Guías (HU-29.1, HU-29.3 y HU-29.4).
 * @security La sesión se verifica en el servidor; el gestor comprueba que la cuenta sea
 * de un administrador y vuelve a exigir RR-37 a RR-40, RR-117 y la combinación única.
 */
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { parseDecimal } from "@/lib/decimal";
import { submittedLists, submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";
import { decodeGuideKey, encodeGuideKey } from "@/lib/guide-key";
import type { GuideKey } from "@/lib/guide-key";
import { decodeKeyParts } from "@/lib/key-parts";
import { getVerifiedSession } from "../db/verified-session";
import type { Session } from "../db/session";
import { deleteGuide, saveGuide } from "../repositories/guides";
import type { ZoneKey } from "../repositories/guides";

const GUIDES = "/admin/actores/guias";
const GUIDE_FIELDS = ["rtn", "licencia", "acreditacion", "anios", "tarifa"];
const GUIDE_LISTS = ["especialidad", "idioma", "municipio"];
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

// Idiomas y especialidades: sin vacíos ni repetidos, hasta el largo de su columna.
function list(data: FormData, name: string): string[] | null {
  const found: string[] = [];
  for (const value of data.getAll(name)) {
    if (typeof value !== "string" || value.trim().length > 100) {
      return null;
    }
    const item = value.trim();
    if (item !== "" && !found.includes(item)) {
      found.push(item);
    }
  }
  return found;
}

function zonesOf(data: FormData): ZoneKey[] | null {
  const found: ZoneKey[] = [];
  for (const value of data.getAll("municipio")) {
    if (typeof value !== "string") {
      return null;
    }
    const parts = decodeKeyParts(value, [100, 100]);
    if (parts === null) {
      return null;
    }
    found.push({ state: parts[0], municipality: parts[1] });
  }
  return found;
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

function validKeyPart(value: string): boolean {
  return value !== "" && value.length <= 30;
}

// Clave actual del guía que se edita; sin ella se registra uno nuevo.
function previousKey(data: FormData): GuideKey | null {
  const rtn = text(data, "guia_rtn");
  const license = text(data, "guia_licencia");
  if (!validKeyPart(rtn) || !validKeyPart(license)) {
    return null;
  }
  return { rtn: rtn, license: license };
}

function databaseErrors(error: unknown): FormState {
  const code = errorField(error, "code");
  const detail = errorField(error, "message");
  const fieldErrors: Record<string, string> = {};
  let message = "No se pudo guardar el guía. Inténtalo de nuevo.";
  if (code === "23505") {
    fieldErrors.rtn = "Ya hay un guía con ese registro y esa licencia.";
  } else if (code === "23514" && detail.startsWith("RR-117")) {
    fieldErrors.municipio = "Está adscrito a una ruta en un municipio que quitaste de su zona. Quita antes la adscripción en Rutas fijas.";
  } else if (code === "23514" && detail.startsWith("RR-38")) {
    fieldErrors.idioma = "Agrega al menos un idioma.";
  } else if (code === "23514" && detail.startsWith("RR-39")) {
    fieldErrors.especialidad = "Agrega al menos una especialidad.";
  } else if (code === "23514" && detail.startsWith("RR-40")) {
    fieldErrors.municipio = "Asigna al menos un municipio.";
  } else if (code === "23503") {
    fieldErrors.municipio = "Un municipio elegido ya no existe. Vuelve a cargar la página.";
  } else if (code === "22023") {
    fieldErrors.contrasena = "La contraseña tiene hasta 72 bytes.";
  } else if (code === "P0002") {
    message = "El guía ya no existe. Vuelve a la lista.";
  }
  if (Object.keys(fieldErrors).length > 0) {
    message = "Revisa los campos marcados.";
  }
  return { status: "error", message: message, fieldErrors: fieldErrors };
}

/**
 * Registra un guía con su cuenta o modifica el que se edita, y lleva a su edición
 * (HU-29.1 y HU-29.3).
 */
export async function saveGuideAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const values = { ...submittedValues(data, GUIDE_FIELDS), ...submittedLists(data, GUIDE_LISTS) };
  const previous = previousKey(data);
  const key = { rtn: text(data, "rtn"), license: text(data, "licencia") };
  const accreditation = text(data, "acreditacion");
  const years = text(data, "anios");
  const rate = parseDecimal(text(data, "tarifa"));
  const specialties = list(data, "especialidad");
  const languages = list(data, "idioma");
  const zone = zonesOf(data);
  // La contraseña se toma tal cual: los espacios también cuentan.
  const rawPassword = data.get("contrasena");
  let password: string | null = null;
  if (typeof rawPassword === "string" && rawPassword !== "") {
    password = rawPassword;
  }
  const fieldErrors: Record<string, string> = {};
  if (!validKeyPart(key.rtn)) {
    fieldErrors.rtn = "Escribe el Registro Turístico Nacional, de hasta 30 caracteres.";
  }
  if (!validKeyPart(key.license)) {
    fieldErrors.licencia = "Escribe el código de licencia, de hasta 30 caracteres.";
  }
  if (accreditation === "" || accreditation.length > 100) {
    fieldErrors.acreditacion = "Escribe su acreditación.";
  }
  if (!/^[0-9]{1,3}$/.test(years)) {
    fieldErrors.anios = "Escribe los años como un número entero, 0 o más.";
  }
  if (rate === null || rate <= 0) {
    fieldErrors.tarifa = "La tarifa es mayor que cero, por ejemplo 320,00.";
  }
  if (specialties === null || specialties.length === 0) {
    fieldErrors.especialidad = "Agrega al menos una especialidad.";
  }
  if (languages === null || languages.length === 0) {
    fieldErrors.idioma = "Agrega al menos un idioma.";
  }
  if (zone === null || zone.length === 0) {
    fieldErrors.municipio = "Asigna al menos un municipio.";
  }
  if (previous === null && password === null) {
    fieldErrors.contrasena = "Escribe la contraseña de su cuenta.";
  }
  if (Object.keys(fieldErrors).length > 0 || rate === null || specialties === null || languages === null || zone === null) {
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fieldErrors, values: values };
  }
  try {
    await saveGuide(session, previous, {
      key: key, accreditation: accreditation, years: Number(years), hourlyRate: rate,
      specialties: specialties, languages: languages, zone: zone, password: password,
    });
  } catch (error) {
    return { ...databaseErrors(error), values: values };
  }
  revalidatePath(GUIDES);
  redirect(GUIDES + "?" + new URLSearchParams({ editar: encodeGuideKey(key) }).toString());
}

// Qué conserva al guía, según la clave foránea que lo impidió (sp_eliminar_guia).
function dependents(error: unknown): string {
  const constraint = errorField(error, "constraint");
  if (constraint === "fk_sirve_guia") {
    return "rutas adscritas";
  }
  if (constraint === "fk_contrata_guia_guia") {
    return "contrataciones";
  }
  if (constraint.startsWith("fk_dirige")) {
    return "experiencias que dirige";
  }
  if (constraint.includes("valida")) {
    return "credenciales validadas";
  }
  return "registros asociados";
}

/** Elimina un guía con su cuenta, salvo que tenga actividad (HU-29.4). */
export async function deleteGuideAction(_previous: FormState, data: FormData): Promise<FormState> {
  const session = await adminSession();
  if (session === null) {
    return NO_SESSION;
  }
  const key = decodeGuideKey(text(data, "guia"));
  if (key === null) {
    return { status: "error", message: "No se reconoce el guía.", fieldErrors: {} };
  }
  const label = "el guía RTN " + key.rtn;
  try {
    await deleteGuide(session, key);
  } catch (error) {
    const code = errorField(error, "code");
    let message = "No se pudo eliminar el guía. Inténtalo de nuevo.";
    if (code === "23503" || code === "23001") {
      message = "El guía RTN " + key.rtn + " no se elimina porque tiene " + dependents(error) + ". Su historial se conserva.";
    } else if (code === "P0002") {
      message = "El guía RTN " + key.rtn + " ya no existe.";
    }
    return { status: "error", message: message, fieldErrors: {} };
  }
  revalidatePath(GUIDES);
  return { status: "ok", message: "Se eliminó " + label + " con su cuenta.", fieldErrors: {} };
}
