/**
 * @file roads.test.ts
 * @author Sebastián Armas
 * @brief Contrato unitario de V16 · Vías y Tramos y conexiones (HU-15 y HU-35).
 */
import { beforeEach, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import { encodeSegmentKey } from "@/lib/segment-key";
import { addSegment, deleteRoad, deleteSegment, loadRoadTerritories, loadRoads, loadSegments, saveRoad, saveSegment } from "./roads";
vi.mock("../db/actor");

const session: Session = { accountId: 1, role: "rol_administrador" };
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

const URDANETA = { state: "Distrito Capital", municipality: "Libertador", name: "Av. Urdaneta" };
const BARALT = { state: "Distrito Capital", municipality: "Libertador", name: "Av. Baralt" };

async function roads(): Promise<void> {
  answers = [[{
    nombre_via: "Av. Urdaneta", tipo_via: "avenida", condicion_terreno: "Asfalto", estado_via: "habilitada",
    modos: ["a pie", "transporte público"], tramos: 4, nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", paradas: 2,
  }]];
  expect(await loadRoads(session)).toEqual([
    { key: URDANETA, type: "avenida", modes: ["a pie", "transporte público"], terrain: "Asfalto", status: "habilitada", segments: 4, stops: 2 },
  ]);
  expect(calls).toEqual([{ statement: "SELECT * FROM rutasvzla.fn_consultar_vias(NULL, NULL)", values: [] }]);
}
it("lista todas las vías con su territorio, sus tramos y sus paradas", roads);

async function territories(): Promise<void> {
  answers = [
    [{ nombre_estado: "Distrito Capital" }, { nombre_estado: "Miranda" }],
    [{ nombre_estado: "Distrito Capital", nombre_municipio: "Libertador" }],
    [{ nombre_estado: "Miranda", nombre_municipio: "Baruta" }, { nombre_estado: "Miranda", nombre_municipio: "Chacao" }],
  ];
  expect(await loadRoadTerritories(session)).toEqual([
    { state: "Distrito Capital", municipalities: ["Libertador"] },
    { state: "Miranda", municipalities: ["Baruta", "Chacao"] },
  ]);
  expect(calls[0].statement).toBe("SELECT * FROM rutasvzla.fn_consultar_estados()");
  expect(calls[2]).toEqual({ statement: "SELECT * FROM rutasvzla.fn_consultar_municipios($1)", values: ["Miranda"] });
}
it("arma los estados con sus municipios para el formulario de la vía", territories);

const DRAFT = { key: URDANETA, type: "avenida", modes: ["a pie"], terrain: "Asfalto", status: "habilitada" };

async function registered(): Promise<void> {
  await saveRoad(session, null, DRAFT);
  expect(calls).toEqual([{
    statement: "CALL rutasvzla.sp_registrar_via($1, $2, $3, $4, $5, $6, $7, $8, $9)",
    values: ["Distrito Capital", "Libertador", "Av. Urdaneta", "avenida", "Asfalto", "habilitada", ["a pie"], [false], [false]],
  }]);
}
it("registra la vía con su primer tramo, sin escalinata ni desnivel (RR-29)", registered);

async function modified(): Promise<void> {
  await saveRoad(session, BARALT, DRAFT);
  expect(calls).toEqual([{
    statement: "CALL rutasvzla.sp_modificar_via($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)",
    values: ["Distrito Capital", "Libertador", "Av. Baralt", "Distrito Capital", "Libertador", "Av. Urdaneta", "avenida", "Asfalto", "habilitada", ["a pie"]],
  }]);
  await deleteRoad(session, URDANETA);
  expect(calls[1]).toEqual({ statement: "CALL rutasvzla.sp_eliminar_via($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Av. Urdaneta"] });
}
it("modifica la vía con su clave anterior y la elimina", modified);

function link(road: { state: string; municipality: string; name: string }, segment: number): Record<string, unknown> {
  return { estado: road.state, municipio: road.municipality, via: road.name, tramo: segment };
}

async function segments(): Promise<void> {
  answers = [
    [{ numero_tramo: 1, tiene_escalinata: false, tiene_desnivel: false, conexiones: [link(URDANETA, 1)] }],
    [
      { numero_tramo: 1, tiene_escalinata: false, tiene_desnivel: true, conexiones: [link(BARALT, 1)] },
      { numero_tramo: 2, tiene_escalinata: true, tiene_desnivel: false, conexiones: [] },
    ],
  ];
  const found = await loadSegments(session, [BARALT, URDANETA], URDANETA);
  expect(calls).toEqual([
    { statement: "SELECT * FROM rutasvzla.fn_consultar_tramos($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Av. Baralt"] },
    { statement: "SELECT * FROM rutasvzla.fn_consultar_tramos($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Av. Urdaneta"] },
  ]);
  expect(found.options).toHaveLength(3);
  expect(found.options[0]).toEqual({ value: encodeSegmentKey({ road: BARALT, number: 1 }), label: "Av. Baralt · tramo 1", detail: "Libertador" });
  expect(found.segments).toEqual([
    { number: 1, hasSlope: true, hasStairs: false, connections: [found.options[0]], blockedReason: null },
    { number: 2, hasSlope: false, hasStairs: true, connections: [], blockedReason: null },
  ]);
}
it("lee los tramos de cada vía para las conexiones y los de la vía elegida", segments);

async function noneSelected(): Promise<void> {
  answers = [[{ numero_tramo: 1, tiene_escalinata: false, tiene_desnivel: false, conexiones: [] }]];
  const found = await loadSegments(session, [URDANETA], null);
  expect(found.segments).toEqual([]);
  expect(found.options).toHaveLength(1);
}
it("sin vía elegida no muestra tramos", noneSelected);

async function added(): Promise<void> {
  answers = [[{ p_numero_tramo: 5 }]];
  expect(await addSegment(session, URDANETA)).toBe(5);
  expect(calls).toEqual([{
    statement: "CALL rutasvzla.sp_registrar_tramo($1, $2, $3, false, false, NULL)",
    values: ["Distrito Capital", "Libertador", "Av. Urdaneta"],
  }]);
}
it("agrega un tramo al final de la vía, sin escalinata ni desnivel", added);

async function saved(): Promise<void> {
  answers = [[
    { numero_tramo: 2, tiene_escalinata: false, tiene_desnivel: false, conexiones: [link(URDANETA, 1), link(BARALT, 3)] },
  ]];
  await saveSegment(session, { road: URDANETA, number: 2 }, { hasStairs: true, hasSlope: false, connections: [{ road: URDANETA, number: 1 }, { road: BARALT, number: 4 }] });
  expect(calls).toEqual([
    { statement: "SELECT * FROM rutasvzla.fn_consultar_tramos($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Av. Urdaneta"] },
    { statement: "CALL rutasvzla.sp_modificar_tramo($1, $2, $3, $4, $5, $6)", values: ["Distrito Capital", "Libertador", "Av. Urdaneta", 2, true, false] },
    {
      statement: "CALL rutasvzla.sp_desconectar_tramos($1, $2, $3, $4, $5, $6, $7, $8)",
      values: ["Distrito Capital", "Libertador", "Av. Urdaneta", 2, "Distrito Capital", "Libertador", "Av. Baralt", 3],
    },
    {
      statement: "CALL rutasvzla.sp_conectar_tramos($1, $2, $3, $4, $5, $6, $7, $8)",
      values: ["Distrito Capital", "Libertador", "Av. Urdaneta", 2, "Distrito Capital", "Libertador", "Av. Baralt", 4],
    },
  ]);
}
it("guarda el tramo y solo cambia las conexiones que se quitaron o agregaron", saved);

async function removed(): Promise<void> {
  await deleteSegment(session, { road: URDANETA, number: 3 });
  expect(calls).toEqual([{ statement: "CALL rutasvzla.sp_eliminar_tramo($1, $2, $3, $4)", values: ["Distrito Capital", "Libertador", "Av. Urdaneta", 3] }]);
}
it("elimina el tramo", removed);
