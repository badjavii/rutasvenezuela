/**
 * @file roads.ts
 * @author Sebastián Armas
 * @brief V16 · Vías (HU-15) y Tramos y conexiones (HU-35) del administrador.
 * @security Requiere una sesión de administrador validada por la capa de aplicación; el
 * gestor comprueba la cuenta y vuelve a exigir RR-29, RR-30 y las claves de la red.
 */
import "server-only";
import { withActor } from "../db/actor";
import type { DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import type { PickerOption } from "@/components/forms/multi-picker";
import type { RoadDraft } from "@/components/views/roads/road-form";
import type { RoadRow } from "@/components/views/roads/roads-views";
import type { SegmentData } from "@/components/views/roads/segment-row";
import { encodeSegmentKey, segmentLabel } from "@/lib/segment-key";
import type { RoadKey, SegmentKey } from "@/lib/segment-key";
import type { TerritoryOption } from "@/lib/territory";
import { callProcedure, readFunction, textField } from "./routine";

export interface SegmentInput {
  hasStairs: boolean;
  hasSlope: boolean;
  connections: SegmentKey[];
}

export interface SegmentsTab {
  options: PickerOption[];
  segments: SegmentData[];
}

function integer(value: unknown, column: string): number {
  const parsed = Number(value);
  if (value === null || value === undefined || typeof value === "boolean" || !Number.isInteger(parsed)) {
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

function toRoad(row: Record<string, unknown>): RoadRow {
  return {
    key: { state: textField(row, "nombre_estado"), municipality: textField(row, "nombre_municipio"), name: textField(row, "nombre_via") },
    type: textField(row, "tipo_via"),
    modes: texts(row.modos, "modos"),
    terrain: textField(row, "condicion_terreno"),
    status: textField(row, "estado_via"),
    segments: integer(row.tramos, "tramos"),
    stops: integer(row.paradas, "paradas"),
  };
}

/**
 * Lista todas las vías con su municipio y estado, sus tramos y sus paradas (HU-15.2).
 * @see fn_consultar_vias
 */
export async function loadRoads(session: Session): Promise<RoadRow[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_vias(NULL, NULL)", []);
  return rows.map(toRoad);
}

/**
 * Estados con sus municipios para ubicar la vía (HU-15.1, criterio 1).
 * @see fn_consultar_estados
 * @see fn_consultar_municipios
 */
export async function loadRoadTerritories(session: Session): Promise<TerritoryOption[]> {
  async function operation(client: DatabaseClient): Promise<TerritoryOption[]> {
    const states = await client.query("SELECT * FROM rutasvzla.fn_consultar_estados()", []);
    const territories: TerritoryOption[] = [];
    for (const row of states.rows as Record<string, unknown>[]) {
      const state = textField(row, "nombre_estado");
      const municipalities = await client.query("SELECT * FROM rutasvzla.fn_consultar_municipios($1)", [state]);
      const names: string[] = [];
      for (const municipality of municipalities.rows as Record<string, unknown>[]) {
        names.push(textField(municipality, "nombre_municipio"));
      }
      territories.push({ state: state, municipalities: names });
    }
    return territories;
  }
  return withActor(session, operation);
}

/**
 * Registra una vía o modifica la que tenía la clave anterior (HU-15.1 y HU-15.3). Al
 * registrarla se crea su primer tramo sin escalinata ni desnivel, porque RR-29 exige un
 * tramo y el formulario aprobado no los pide; se ajustan en Tramos y conexiones.
 * @see sp_registrar_via
 * @see sp_modificar_via
 */
export async function saveRoad(session: Session, previous: RoadKey | null, draft: RoadDraft): Promise<void> {
  if (previous === null) {
    await callProcedure(session, "CALL rutasvzla.sp_registrar_via($1, $2, $3, $4, $5, $6, $7, $8, $9)", [
      draft.key.state, draft.key.municipality, draft.key.name, draft.type, draft.terrain, draft.status, draft.modes, [false], [false],
    ]);
    return;
  }
  await callProcedure(session, "CALL rutasvzla.sp_modificar_via($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)", [
    previous.state, previous.municipality, previous.name,
    draft.key.state, draft.key.municipality, draft.key.name, draft.type, draft.terrain, draft.status, draft.modes,
  ]);
}

/**
 * Elimina una vía con sus tramos; el gestor la conserva si algo depende de ella (HU-15.4).
 * @see sp_eliminar_via
 */
export async function deleteRoad(session: Session, road: RoadKey): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_via($1, $2, $3)", [road.state, road.municipality, road.name]);
}

const SEGMENTS = "SELECT * FROM rutasvzla.fn_consultar_tramos($1, $2, $3)";

function sameRoad(first: RoadKey, second: RoadKey): boolean {
  return first.state === second.state && first.municipality === second.municipality && first.name === second.name;
}

function record(value: unknown, column: string): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return value as Record<string, unknown>;
}

function connectionsOf(row: Record<string, unknown>): SegmentKey[] {
  if (!Array.isArray(row.conexiones)) {
    throw new Error("Respuesta inesperada del gestor: conexiones");
  }
  const found: SegmentKey[] = [];
  for (const item of row.conexiones) {
    const link = record(item, "conexiones");
    found.push({
      road: { state: textField(link, "estado"), municipality: textField(link, "municipio"), name: textField(link, "via") },
      number: integer(link.tramo, "conexiones.tramo"),
    });
  }
  return found;
}

function optionOf(key: SegmentKey): PickerOption {
  return { value: encodeSegmentKey(key), label: segmentLabel(key), detail: key.road.municipality };
}

/**
 * Lee los tramos de cada vía: todos son opciones de conexión, y los de la vía elegida se
 * muestran con sus conexiones (HU-35.2).
 * @param roads - Vías listadas, en el orden del selector.
 * @param selected - Vía elegida, o null si todavía no se elige.
 * @see fn_consultar_tramos
 */
export async function loadSegments(session: Session, roads: RoadKey[], selected: RoadKey | null): Promise<SegmentsTab> {
  async function operation(client: DatabaseClient): Promise<SegmentsTab> {
    const options: PickerOption[] = [];
    let chosen: Record<string, unknown>[] = [];
    for (const road of roads) {
      const result = await client.query(SEGMENTS, [road.state, road.municipality, road.name]);
      const rows = result.rows as Record<string, unknown>[];
      for (const row of rows) {
        options.push(optionOf({ road: road, number: integer(row.numero_tramo, "numero_tramo") }));
      }
      if (selected !== null && sameRoad(road, selected)) {
        chosen = rows;
      }
    }
    function toSegment(row: Record<string, unknown>): SegmentData {
      return {
        number: integer(row.numero_tramo, "numero_tramo"),
        hasSlope: row.tiene_desnivel === true,
        hasStairs: row.tiene_escalinata === true,
        connections: connectionsOf(row).map(optionOf),
        blockedReason: null,
      };
    }
    return { options: options, segments: chosen.map(toSegment) };
  }
  return withActor(session, operation);
}

/**
 * Agrega un tramo al final de la vía, sin escalinata ni desnivel (HU-35.1).
 * @return Número del tramo nuevo.
 * @see sp_registrar_tramo
 */
export async function addSegment(session: Session, road: RoadKey): Promise<number> {
  const rows = await readFunction(session, "CALL rutasvzla.sp_registrar_tramo($1, $2, $3, false, false, NULL)", [
    road.state, road.municipality, road.name,
  ]);
  return integer(rows[0]?.p_numero_tramo, "p_numero_tramo");
}

function sameSegment(first: SegmentKey, second: SegmentKey): boolean {
  return first.number === second.number && sameRoad(first.road, second.road);
}

function containsSegment(list: SegmentKey[], key: SegmentKey): boolean {
  for (const item of list) {
    if (sameSegment(item, key)) {
      return true;
    }
  }
  return false;
}

function pairValues(first: SegmentKey, second: SegmentKey): unknown[] {
  return [first.road.state, first.road.municipality, first.road.name, first.number, second.road.state, second.road.municipality, second.road.name, second.number];
}

/**
 * Guarda si el tramo tiene escalinata o desnivel, y quita o agrega solo las conexiones
 * que cambiaron, en una transacción (HU-35.3).
 * @see sp_modificar_tramo
 * @see sp_conectar_tramos
 * @see sp_desconectar_tramos
 */
export async function saveSegment(session: Session, segment: SegmentKey, input: SegmentInput): Promise<void> {
  async function operation(client: DatabaseClient): Promise<void> {
    const road = segment.road;
    const result = await client.query(SEGMENTS, [road.state, road.municipality, road.name]);
    let current: SegmentKey[] = [];
    for (const row of result.rows as Record<string, unknown>[]) {
      if (integer(row.numero_tramo, "numero_tramo") === segment.number) {
        current = connectionsOf(row);
      }
    }
    await client.query("CALL rutasvzla.sp_modificar_tramo($1, $2, $3, $4, $5, $6)", [
      road.state, road.municipality, road.name, segment.number, input.hasStairs, input.hasSlope,
    ]);
    for (const link of current) {
      if (!containsSegment(input.connections, link)) {
        await client.query("CALL rutasvzla.sp_desconectar_tramos($1, $2, $3, $4, $5, $6, $7, $8)", pairValues(segment, link));
      }
    }
    for (const link of input.connections) {
      if (!containsSegment(current, link)) {
        await client.query("CALL rutasvzla.sp_conectar_tramos($1, $2, $3, $4, $5, $6, $7, $8)", pairValues(segment, link));
      }
    }
  }
  await withActor(session, operation);
}

/**
 * Elimina un tramo; el gestor lo conserva si algo depende de él o si es el último (HU-35.4).
 * @see sp_eliminar_tramo
 */
export async function deleteSegment(session: Session, segment: SegmentKey): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_tramo($1, $2, $3, $4)", [
    segment.road.state, segment.road.municipality, segment.road.name, segment.number,
  ]);
}
