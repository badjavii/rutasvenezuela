/**
 * @file guides.ts
 * @author Sebastián Armas
 * @brief V18 · Guías del administrador (HU-29).
 * @security Requiere una sesión de administrador validada por la capa de aplicación; el
 * gestor comprueba la cuenta y vuelve a exigir RR-37 a RR-40 y la combinación única.
 */
import "server-only";
import type { Session } from "../db/session";
import type { PickerOption } from "@/components/forms/multi-picker";
import type { GuideRow } from "@/components/views/actors/actors-views";
import type { GuideDraft } from "@/components/views/actors/guide-form";
import type { GuideKey } from "@/lib/guide-key";
import { encodeKeyParts } from "@/lib/key-parts";
import { callProcedure, readFunction, textField } from "./routine";

export interface ZoneKey {
  state: string;
  municipality: string;
}

export interface GuideInput {
  key: GuideKey;
  accreditation: string;
  years: number;
  hourlyRate: number;
  specialties: string[];
  languages: string[];
  zone: ZoneKey[];
  /** Contraseña de su cuenta; null al editar la conserva. */
  password: string | null;
}

function integer(value: unknown, column: string): number {
  const parsed = Number(value);
  if (value === null || value === undefined || typeof value === "boolean" || !Number.isInteger(parsed)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

// PostgreSQL entrega NUMERIC como texto para no perder precisión.
function decimal(value: unknown, column: string): number {
  const parsed = Number(value);
  if (value === null || value === undefined || typeof value === "boolean" || Number.isNaN(parsed)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

function texts(value: unknown, column: string): string[] {
  if (!Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  const found: string[] = [];
  for (const item of value) {
    if (typeof item !== "string") {
      throw new Error("Respuesta inesperada del gestor: " + column);
    }
    found.push(item);
  }
  return found;
}

function zones(value: unknown, column: string): ZoneKey[] {
  if (!Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  const found: ZoneKey[] = [];
  for (const item of value) {
    if (typeof item !== "object" || item === null || Array.isArray(item)) {
      throw new Error("Respuesta inesperada del gestor: " + column);
    }
    const zone = item as Record<string, unknown>;
    found.push({ state: textField(zone, "estado"), municipality: textField(zone, "municipio") });
  }
  return found;
}

function municipalityName(zone: ZoneKey): string {
  return zone.municipality;
}

function toGuide(row: Record<string, unknown>): GuideRow {
  return {
    key: { rtn: textField(row, "rtn"), license: textField(row, "codigo_licencia") },
    accreditation: textField(row, "acreditacion"),
    years: integer(row.anios_trayectoria, "anios_trayectoria"),
    specialties: texts(row.especialidades, "especialidades"),
    languages: texts(row.idiomas, "idiomas"),
    hourlyRate: decimal(row.tarifa_horaria, "tarifa_horaria"),
    zone: zones(row.municipios, "municipios").map(municipalityName),
    // `valida` (credenciales validadas) llega con el trabajo de Valeria; mientras no
    // exista, el gestor tampoco la cuenta para impedir la eliminación.
    activity: {
      routes: integer(row.rutas, "rutas"),
      experiences: integer(row.experiencias, "experiencias"),
      hires: integer(row.contrataciones, "contrataciones"),
      validations: 0,
    },
  };
}

/**
 * Lista los guías con su perfil, su zona y su actividad (HU-29.2, criterio 1).
 * @see fn_consultar_guias
 */
export async function loadGuides(session: Session): Promise<GuideRow[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_guias()", []);
  return rows.map(toGuide);
}

function zoneOption(zone: ZoneKey): PickerOption {
  return { value: encodeKeyParts([zone.state, zone.municipality]), label: zone.municipality, detail: zone.state };
}

function isNotFound(error: unknown): boolean {
  return typeof error === "object" && error !== null && "code" in error && error.code === "P0002";
}

/**
 * Lee un guía con todos sus datos para editarlo (HU-29.2, criterio 2).
 * @return El guía, o null si no existe.
 * @see fn_consultar_guia
 */
export async function loadGuide(session: Session, key: GuideKey): Promise<GuideDraft | null> {
  let rows: Record<string, unknown>[] = [];
  try {
    rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_guia($1, $2)", [key.rtn, key.license]);
  } catch (error) {
    if (isNotFound(error)) {
      return null;
    }
    throw error;
  }
  if (rows.length === 0) {
    return null;
  }
  const row = rows[0];
  return {
    key: key,
    accreditation: textField(row, "acreditacion"),
    years: integer(row.anios_trayectoria, "anios_trayectoria"),
    specialties: texts(row.especialidades, "especialidades"),
    languages: texts(row.idiomas, "idiomas"),
    hourlyRate: decimal(row.tarifa_horaria, "tarifa_horaria").toFixed(2).replace(".", ","),
    zone: zones(row.zonas, "zonas").map(zoneOption),
  };
}

function zoneJson(input: GuideInput): string {
  const list: { estado: string; municipio: string }[] = [];
  for (const zone of input.zone) {
    list.push({ estado: zone.state, municipio: zone.municipality });
  }
  return JSON.stringify(list);
}

/**
 * Registra un guía con su cuenta, o modifica el que tenía la clave anterior (HU-29.1 y
 * HU-29.3). Las listas son completas: lo que falta se quita.
 * @see sp_registrar_guia
 * @see sp_modificar_guia
 */
export async function saveGuide(session: Session, previous: GuideKey | null, input: GuideInput): Promise<void> {
  if (previous === null) {
    await callProcedure(session, "CALL rutasvzla.sp_registrar_guia($1, $2, $3, $4, $5, $6, $7, $8, $9)", [
      input.key.rtn, input.key.license, input.accreditation, input.years, input.hourlyRate, input.password,
      input.languages, input.specialties, zoneJson(input),
    ]);
    return;
  }
  await callProcedure(session, "CALL rutasvzla.sp_modificar_guia($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)", [
    previous.rtn, previous.license, input.key.rtn, input.key.license, input.accreditation, input.years, input.hourlyRate,
    input.password, input.languages, input.specialties, zoneJson(input),
  ]);
}

/**
 * Elimina un guía y su cuenta; el gestor lo conserva si tiene actividad (HU-29.4).
 * @see sp_eliminar_guia
 */
export async function deleteGuide(session: Session, key: GuideKey): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_guia($1, $2)", [key.rtn, key.license]);
}
