/**
 * @file route-flow.ts
 * @author Sebastián Armas
 * @brief Reporte RP-3 (V21): afluencia y calidad percibida por ruta.
 * @security Requiere una sesión de ente o de funcionario validada por la capa de
 * aplicación; el gestor resuelve la institución y limita las rutas a su competencia.
 */
import "server-only";
import type { Session } from "../db/session";
import type { RouteFlowRow } from "@/components/views/route-flow/route-flow-report";
import type { TerritoryOption } from "@/lib/territory";
import type { RouteFlowFilters } from "../reports/route-flow-filters";
import { readFunction, textField } from "./routine";

export interface RouteFlowScope {
  institution: string;
  competence: TerritoryOption[];
}

function count(value: unknown, column: string): number {
  const parsed = Number(value);
  if (value === null || value === undefined || typeof value === "boolean" || !Number.isInteger(parsed) || parsed < 0) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

function average(value: unknown, column: string): number | null {
  if (value === null || value === undefined) {
    return null;
  }
  const parsed = Number(value);
  if (typeof value === "boolean" || !Number.isFinite(parsed)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

/**
 * Lee la denominación de la institución y los municipios de su competencia, agrupados
 * por estado, para el encabezado y los filtros de V21 (criterio 5).
 * @see fn_competencia_afluencia
 */
export async function loadRouteFlowScope(session: Session): Promise<RouteFlowScope> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_competencia_afluencia()", []);
  const competence: TerritoryOption[] = [];
  let institution = "";
  for (const row of rows) {
    institution = textField(row, "denominacion");
    const state = textField(row, "nombre_estado");
    const municipality = textField(row, "nombre_municipio");
    let found: TerritoryOption | null = null;
    for (const option of competence) {
      if (option.state === state) {
        found = option;
      }
    }
    if (found === null) {
      competence.push({ state: state, municipalities: [municipality] });
    } else {
      found.municipalities.push(municipality);
    }
  }
  return { institution: institution, competence: competence };
}

function toRow(row: Record<string, unknown>): RouteFlowRow {
  const state = textField(row, "nombre_estado");
  const municipality = textField(row, "nombre_municipio");
  const name = textField(row, "nombre_ruta");
  let kind: RouteFlowRow["kind"] = "dinámica pública";
  if (textField(row, "tipo_ruta") === "fija") {
    kind = "fija";
  }
  let landmark: RouteFlowRow["topLandmark"] = null;
  if (row.hito_mas_visitado !== null && row.hito_mas_visitado !== undefined) {
    landmark = { name: textField(row, "hito_mas_visitado"), passes: count(row.visitas_hito, "visitas_hito") };
  }
  return {
    id: state + "/" + municipality + "/" + name,
    name: name,
    kind: kind,
    originState: state,
    originMunicipality: municipality,
    started: count(row.iniciados, "iniciados"),
    completed: count(row.completados, "completados"),
    abandoned: count(row.abandonados, "abandonados"),
    rating: average(row.calificacion_promedio, "calificacion_promedio"),
    safety: average(row.seguridad_promedio, "seguridad_promedio"),
    evaluations: count(row.evaluaciones, "evaluaciones"),
    topLandmark: landmark,
  };
}

function orNull(value: string): string | null {
  if (value === "") {
    return null;
  }
  return value;
}

/**
 * Lee una fila por ruta fija o dinámica pública de la competencia, con los filtros de la
 * vista (criterios 1 a 6). Un rango inválido no llega al gestor: la vista ya muestra el error.
 * @see fn_reporte_afluencia
 */
export async function loadRouteFlow(session: Session, filters: RouteFlowFilters): Promise<RouteFlowRow[]> {
  if (filters.error !== "") {
    return [];
  }
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_reporte_afluencia($1, $2, $3, $4)", [
    orNull(filters.state), orNull(filters.municipality), orNull(filters.from), orNull(filters.to),
  ]);
  return rows.map(toRow);
}
