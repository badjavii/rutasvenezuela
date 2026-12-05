/**
 * @file route-flow.test.ts
 * @author Sebastián Armas
 * @brief Contrato unitario del reporte RP-3 (V21): competencia y afluencia por ruta.
 */
import { beforeEach, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import { loadRouteFlow, loadRouteFlowScope } from "./route-flow";
vi.mock("../db/actor");

const session: Session = { accountId: 4, role: "rol_funcionario" };
let calls: { statement: string; values: unknown[] }[] = [];
let answers: Record<string, unknown>[][] = [];

function result(rows: Record<string, unknown>[]): QueryResult {
  return { command: "SELECT", rowCount: rows.length, oid: 0, fields: [], rows: rows };
}

async function query(statement: string, values?: unknown[]): Promise<QueryResult> {
  calls.push({ statement: statement, values: values ?? [] });
  return result(answers.shift() ?? []);
}

function release(): void {}

async function execute<Result>(received: Session, operation: ActorOperation<Result>): Promise<Result> {
  expect(received).toEqual(session);
  const client: DatabaseClient = { query: query, release: release };
  return operation(client);
}

function reset(): void {
  calls = [];
  answers = [];
  vi.mocked(withActor).mockImplementation(execute);
}
beforeEach(reset);

async function scope(): Promise<void> {
  answers = [[
    { denominacion: "Instituto de Patrimonio Cultural", nombre_estado: "Distrito Capital", nombre_municipio: "Libertador" },
    { denominacion: "Instituto de Patrimonio Cultural", nombre_estado: "Miranda", nombre_municipio: "Baruta" },
    { denominacion: "Instituto de Patrimonio Cultural", nombre_estado: "Miranda", nombre_municipio: "Chacao" },
  ]];
  expect(await loadRouteFlowScope(session)).toEqual({
    institution: "Instituto de Patrimonio Cultural",
    competence: [
      { state: "Distrito Capital", municipalities: ["Libertador"] },
      { state: "Miranda", municipalities: ["Baruta", "Chacao"] },
    ],
  });
  expect(calls[0].statement).toBe("SELECT * FROM rutasvzla.fn_competencia_afluencia()");
}
it("agrupa la competencia de la institución por estado", scope);

async function noCompetence(): Promise<void> {
  expect(await loadRouteFlowScope(session)).toEqual({ institution: "", competence: [] });
}
it("sin competencia no hay municipios que ofrecer", noCompetence);

const FILTERS = { from: "2026-09-06", to: "2026-12-05", error: "", state: "Miranda", municipality: "" };

async function rows(): Promise<void> {
  answers = [[
    {
      nombre_estado: "Miranda", nombre_municipio: "Chacao", nombre_ruta: "Ruta verde del este", tipo_ruta: "fija",
      iniciados: 12, completados: 8, abandonados: 3, porcentaje_finalizacion: "66.67", evaluaciones: 5,
      calificacion_promedio: "4.20", seguridad_promedio: "3.60", hito_mas_visitado: "Plaza Altamira", visitas_hito: 11,
    },
    {
      nombre_estado: "Miranda", nombre_municipio: "Sucre", nombre_ruta: "Petare a pie", tipo_ruta: "dinámica",
      iniciados: 0, completados: 0, abandonados: 0, porcentaje_finalizacion: null, evaluaciones: 0,
      calificacion_promedio: null, seguridad_promedio: null, hito_mas_visitado: null, visitas_hito: null,
    },
  ]];
  const found = await loadRouteFlow(session, FILTERS);
  expect(calls).toEqual([
    { statement: "SELECT * FROM rutasvzla.fn_reporte_afluencia($1, $2, $3, $4)", values: ["Miranda", null, "2026-09-06", "2026-12-05"] },
  ]);
  expect(found).toEqual([
    {
      id: "Miranda/Chacao/Ruta verde del este", name: "Ruta verde del este", kind: "fija", originState: "Miranda", originMunicipality: "Chacao",
      started: 12, completed: 8, abandoned: 3, rating: 4.2, safety: 3.6, evaluations: 5, topLandmark: { name: "Plaza Altamira", passes: 11 },
    },
    {
      id: "Miranda/Sucre/Petare a pie", name: "Petare a pie", kind: "dinámica pública", originState: "Miranda", originMunicipality: "Sucre",
      started: 0, completed: 0, abandoned: 0, rating: null, safety: null, evaluations: 0, topLandmark: null,
    },
  ]);
}
it("lee la afluencia de cada ruta con los filtros de la vista", rows);

async function invalidRange(): Promise<void> {
  expect(await loadRouteFlow(session, { ...FILTERS, error: "La fecha inicial es posterior a la final." })).toEqual([]);
  expect(calls).toEqual([]);
}
it("no consulta con un rango de fechas inválido", invalidRange);
