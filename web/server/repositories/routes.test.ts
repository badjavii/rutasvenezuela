/**
 * @file routes.test.ts
 * @author Sebastián Armas
 * @brief Contrato unitario de Explorar rutas (V02, HU-03).
 */
import { beforeEach, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import type { ExploreFilters } from "@/server/routes/explore-filters";
import { exploreRoutes, loadExploreCatalog } from "./routes";
vi.mock("../db/actor");

const session: Session = { accountId: 7, role: "rol_visitante" };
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

function filters(change: Partial<ExploreFilters>): ExploreFilters {
  return { category: "Museo", scope: "municipio", state: "Distrito Capital", municipality: "Libertador", order: "calificacion", ready: true, ...change };
}

function row(name: string, change: Record<string, unknown>): Record<string, unknown> {
  return {
    nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_ruta: name, tipo_ruta: "fija",
    duracion_estimada: 90, mejor_horario_inicio: "09:00:00", nivel_dificultad: "media", origen: "Plaza",
    hitos_categoria: 1, total_hitos: 3, calificacion_promedio: null, evaluaciones: 0, creador: null, ...change,
  };
}

async function catalog(): Promise<void> {
  answers = [
    [{ denominacion: "Museo" }, { denominacion: "Naturaleza" }],
    [
      { nombre_estado: "Distrito Capital", nombre_municipio: "Libertador" },
      { nombre_estado: "Miranda", nombre_municipio: "Baruta" },
      { nombre_estado: "Miranda", nombre_municipio: "Sucre" },
    ],
  ];
  expect(await loadExploreCatalog(session)).toEqual({
    categories: ["Museo", "Naturaleza"],
    territories: [
      { state: "Distrito Capital", municipalities: ["Libertador"] },
      { state: "Miranda", municipalities: ["Baruta", "Sucre"] },
    ],
  });
  function statementOf(call: { statement: string }): string {
    return call.statement;
  }
  expect(calls.map(statementOf)).toEqual([
    "SELECT * FROM rutasvzla.fn_categorias_explorar()",
    "SELECT * FROM rutasvzla.fn_territorios_explorar()",
  ]);
}
it("agrupa los municipios de cada estado para los filtros", catalog);

async function incomplete(): Promise<void> {
  expect(await exploreRoutes(session, filters({ ready: false }))).toEqual([]);
  expect(calls).toEqual([]);
}
it("no consulta el gestor mientras el filtro está incompleto", incomplete);

async function scope(): Promise<void> {
  await exploreRoutes(session, filters({}));
  await exploreRoutes(session, filters({ scope: "estado", municipality: "" }));
  expect(calls).toEqual([
    { statement: "SELECT * FROM rutasvzla.fn_listar_rutas($1, $2, $3)", values: ["Museo", "Distrito Capital", "Libertador"] },
    { statement: "SELECT * FROM rutasvzla.fn_listar_rutas($1, $2, $3)", values: ["Museo", "Distrito Capital", null] },
  ]);
}
it("filtra por municipio o por todo el estado", scope);

async function mapping(): Promise<void> {
  answers = [[row("Paseo", { tipo_ruta: "dinámica", calificacion_promedio: "4.5", evaluaciones: 2, creador: "Ana Rojas", duracion_estimada: null, nivel_dificultad: null })]];
  expect(await exploreRoutes(session, filters({}))).toEqual([{
    key: { state: "Distrito Capital", municipality: "Libertador", name: "Paseo" },
    kind: "dinámica",
    origin: "Plaza",
    matchingLandmarks: 1,
    totalLandmarks: 3,
    durationMinutes: null,
    difficulty: null,
    rating: 4.5,
    evaluations: 2,
    creator: "Ana Rojas",
  }]);
}
it("convierte cada fila en un resultado de V02", mapping);

async function ordering(): Promise<void> {
  const rows = [
    row("A", { calificacion_promedio: null, duracion_estimada: 60, nivel_dificultad: "alta" }),
    row("B", { calificacion_promedio: "4.0", duracion_estimada: null, nivel_dificultad: "baja" }),
    row("C", { calificacion_promedio: "4.8", duracion_estimada: 120, nivel_dificultad: null }),
    row("D", { calificacion_promedio: "4.0", duracion_estimada: 30, nivel_dificultad: "media" }),
  ];
  async function names(order: ExploreFilters["order"]): Promise<string[]> {
    answers = [rows];
    const found = await exploreRoutes(session, filters({ order: order }));
    const list: string[] = [];
    for (const item of found) {
      list.push(item.key.name);
    }
    return list;
  }
  expect(await names("calificacion")).toEqual(["C", "B", "D", "A"]);
  expect(await names("duracion")).toEqual(["D", "A", "C", "B"]);
  expect(await names("dificultad")).toEqual(["B", "D", "A", "C"]);
}
it("ordena por calificación, duración o dificultad, con los datos vacíos al final", ordering);
