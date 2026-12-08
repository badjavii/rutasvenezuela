/**
 * @file fixed-routes.ts
 * @author Sebastián Armas
 * @brief V17 · Rutas fijas del administrador (HU-17) y sus guías adscritos (HU-28).
 * @security Requiere una sesión de administrador validada por la capa de aplicación; el
 * gestor comprueba la cuenta y vuelve a exigir las reglas de la ruta y de la secuencia.
 */
import "server-only";
import { withActor } from "../db/actor";
import type { DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import type { PickerOption } from "@/components/forms/multi-picker";
import type { SequenceItem } from "@/components/forms/sequence-editor";
import type { FixedRouteSummary } from "@/components/views/fixed-routes/fixed-routes";
import type { FixedRouteDraft } from "@/components/views/fixed-routes/fixed-route-editor";
import { encodeGuideKey } from "@/lib/guide-key";
import type { GuideKey } from "@/lib/guide-key";
import { encodeRouteElement } from "@/lib/route-element";
import type { RouteElement } from "@/lib/route-element";
import type { RouteKey } from "@/lib/route-links";
import { readFunction, textField } from "./routine";

export interface FixedRouteOptions {
  elements: SequenceItem[];
  guides: PickerOption[];
}

export interface FixedRouteInput {
  name: string;
  durationMinutes: number;
  bestStart: string;
  difficulty: string;
  elements: RouteElement[];
  guides: GuideKey[];
}

function integer(value: unknown, column: string): number {
  const parsed = Number(value);
  if (value === null || value === undefined || typeof value === "boolean" || !Number.isInteger(parsed)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

function toSummary(row: Record<string, unknown>): FixedRouteSummary {
  return {
    key: { state: textField(row, "nombre_estado"), municipality: textField(row, "nombre_municipio"), name: textField(row, "nombre_ruta") },
    steps: integer(row.hitos, "hitos") + integer(row.paradas, "paradas"),
    guides: integer(row.guias, "guias"),
  };
}

/**
 * Lista las rutas fijas con el número de pasos y de guías (HU-17.2, criterio 1).
 * @see fn_consultar_rutas_fijas
 */
export async function loadFixedRoutes(session: Session): Promise<FixedRouteSummary[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_rutas_fijas()", []);
  return rows.map(toSummary);
}

function toElementOption(row: Record<string, unknown>): SequenceItem {
  if (row.tipo === "parada") {
    const code = textField(row, "codigo_terminal");
    return {
      value: encodeRouteElement({ kind: "parada", terminalCode: code }),
      label: textField(row, "nombre"),
      detail: code + " · " + textField(row, "modalidad"),
      kind: "Parada",
    };
  }
  const landmark = {
    state: textField(row, "nombre_estado"),
    municipality: textField(row, "nombre_municipio"),
    parish: textField(row, "nombre_parroquia"),
    name: textField(row, "nombre"),
  };
  return {
    value: encodeRouteElement({ kind: "hito", landmark: landmark }),
    label: landmark.name,
    detail: landmark.parish + " · " + landmark.municipality,
    kind: "Hito",
  };
}

function languages(value: unknown): string {
  if (!Array.isArray(value)) {
    return "";
  }
  return value.join(", ");
}

function toGuideOption(row: Record<string, unknown>): PickerOption {
  const rtn = textField(row, "rtn");
  const license = textField(row, "codigo_licencia");
  let detail = license;
  const spoken = languages(row.idiomas);
  if (spoken !== "") {
    detail = license + " · " + spoken;
  }
  return { value: encodeGuideKey({ rtn: rtn, license: license }), label: "RTN " + rtn, detail: detail };
}

/**
 * Hitos y paradas para la secuencia, y guías registrados para adscribir (HU-17.1 y HU-28).
 * @see fn_elementos_ruta_fija
 * @see fn_consultar_guias
 */
export async function loadFixedRouteOptions(session: Session): Promise<FixedRouteOptions> {
  async function operation(client: DatabaseClient): Promise<FixedRouteOptions> {
    const elements = await client.query("SELECT * FROM rutasvzla.fn_elementos_ruta_fija()", []);
    const guides = await client.query("SELECT * FROM rutasvzla.fn_consultar_guias()", []);
    return {
      elements: (elements.rows as Record<string, unknown>[]).map(toElementOption),
      guides: (guides.rows as Record<string, unknown>[]).map(toGuideOption),
    };
  }
  return withActor(session, operation);
}

function record(value: unknown, column: string): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return value as Record<string, unknown>;
}

function records(value: unknown, column: string): Record<string, unknown>[] {
  if (!Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  const found: Record<string, unknown>[] = [];
  for (const item of value) {
    found.push(record(item, column));
  }
  return found;
}

function stepValue(step: Record<string, unknown>): string {
  if (step.tipo === "parada") {
    return encodeRouteElement({ kind: "parada", terminalCode: textField(step, "codigo") });
  }
  return encodeRouteElement({
    kind: "hito",
    landmark: {
      state: textField(step, "estado"),
      municipality: textField(step, "municipio"),
      parish: textField(step, "parroquia"),
      name: textField(step, "nombre"),
    },
  });
}

// Busca la etiqueta de un elemento entre las opciones; si no está, muestra su clave.
function optionFor<Option extends PickerOption>(value: string, options: Option[], fallback: Option): Option {
  for (const option of options) {
    if (option.value === value) {
      return option;
    }
  }
  return fallback;
}

function isNotFound(error: unknown): boolean {
  return typeof error === "object" && error !== null && "code" in error && error.code === "P0002";
}

/**
 * Lee una ruta fija para editarla: secuencia, datos y guías (HU-17.2, criterio 2). Una ruta
 * que no existe devuelve null.
 * @see fn_consultar_ruta_fija
 */
export async function loadFixedRoute(session: Session, key: RouteKey, options: FixedRouteOptions): Promise<FixedRouteDraft | null> {
  let rows: Record<string, unknown>[] = [];
  try {
    rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_ruta_fija($1, $2, $3)", [key.state, key.municipality, key.name]);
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
  const elements: SequenceItem[] = [];
  for (const step of records(row.secuencia, "secuencia")) {
    const value = stepValue(step);
    let label = "";
    let kind = "Hito";
    if (step.tipo === "parada") {
      label = textField(step, "codigo");
      kind = "Parada";
    } else {
      label = textField(step, "nombre");
    }
    elements.push(optionFor(value, options.elements, { value: value, label: label, detail: "", kind: kind }));
  }
  const guides: PickerOption[] = [];
  for (const guide of records(row.guias, "guias")) {
    const rtn = textField(guide, "rtn");
    const license = textField(guide, "codigo_licencia");
    const value = encodeGuideKey({ rtn: rtn, license: license });
    guides.push(optionFor(value, options.guides, { value: value, label: "RTN " + rtn, detail: license }));
  }
  return {
    key: key,
    elements: elements,
    durationMinutes: integer(row.duracion_estimada, "duracion_estimada"),
    bestStart: textField(row, "mejor_horario_inicio").slice(0, 5),
    difficulty: textField(row, "nivel_dificultad"),
    guides: guides,
  };
}

function sequenceJson(elements: RouteElement[]): string {
  const steps: Record<string, string>[] = [];
  for (const element of elements) {
    if (element.kind === "parada") {
      steps.push({ tipo: "parada", codigo: element.terminalCode });
    } else {
      steps.push({
        tipo: "hito",
        estado: element.landmark.state,
        municipio: element.landmark.municipality,
        parroquia: element.landmark.parish,
        nombre: element.landmark.name,
      });
    }
  }
  return JSON.stringify(steps);
}

function guideId(guide: GuideKey): string {
  return encodeGuideKey(guide);
}

/**
 * Registra o modifica la ruta fija y deja adscritos exactamente los guías elegidos, en una
 * sola transacción (HU-17.1, HU-17.3 y HU-28). La ruta toma el estado y el municipio de
 * su hito de origen.
 * @param previous - Clave actual de la ruta, o null para registrar una nueva.
 * @returns La clave con la que queda la ruta.
 * @see sp_registrar_ruta_fija
 * @see sp_modificar_ruta_fija
 * @see sp_adscribir_guia
 * @see sp_quitar_adscripcion
 */
export async function saveFixedRoute(session: Session, previous: RouteKey | null, input: FixedRouteInput): Promise<RouteKey> {
  const origin = input.elements[0];
  if (origin === undefined || origin.kind !== "hito") {
    throw new Error("La secuencia debe empezar en un hito.");
  }
  const key: RouteKey = { state: origin.landmark.state, municipality: origin.landmark.municipality, name: input.name };
  const sequence = sequenceJson(input.elements);
  async function operation(client: DatabaseClient): Promise<RouteKey> {
    const current: GuideKey[] = [];
    if (previous === null) {
      await client.query("CALL rutasvzla.sp_registrar_ruta_fija($1, $2, $3, $4, $5, $6, $7)", [
        key.state, key.municipality, key.name, input.durationMinutes, input.bestStart, input.difficulty, sequence,
      ]);
    } else {
      await client.query("CALL rutasvzla.sp_modificar_ruta_fija($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)", [
        previous.state, previous.municipality, previous.name, key.state, key.municipality, key.name,
        input.durationMinutes, input.bestStart, input.difficulty, sequence,
      ]);
      const detail = await client.query("SELECT guias FROM rutasvzla.fn_consultar_ruta_fija($1, $2, $3)", [key.state, key.municipality, key.name]);
      for (const row of detail.rows as Record<string, unknown>[]) {
        for (const guide of records(row.guias, "guias")) {
          current.push({ rtn: textField(guide, "rtn"), license: textField(guide, "codigo_licencia") });
        }
      }
    }
    const wanted = new Set(input.guides.map(guideId));
    const kept = new Set(current.map(guideId));
    for (const guide of current) {
      if (!wanted.has(guideId(guide))) {
        await client.query("CALL rutasvzla.sp_quitar_adscripcion($1, $2, $3, $4, $5)", [guide.rtn, guide.license, key.state, key.municipality, key.name]);
      }
    }
    for (const guide of input.guides) {
      if (!kept.has(guideId(guide))) {
        await client.query("CALL rutasvzla.sp_adscribir_guia($1, $2, $3, $4, $5)", [guide.rtn, guide.license, key.state, key.municipality, key.name]);
      }
    }
    return key;
  }
  return withActor(session, operation);
}

/**
 * Elimina una ruta fija sin historial (HU-17.4). Con recorridos, experiencias,
 * contrataciones o evaluaciones, el gestor la rechaza.
 * @see sp_eliminar_ruta_fija
 */
export async function deleteFixedRoute(session: Session, key: RouteKey): Promise<void> {
  async function operation(client: DatabaseClient): Promise<void> {
    await client.query("CALL rutasvzla.sp_eliminar_ruta_fija($1, $2, $3)", [key.state, key.municipality, key.name]);
  }
  await withActor(session, operation);
}
