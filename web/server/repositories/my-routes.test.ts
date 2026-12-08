/**
 * @file my-routes.test.ts
 * @author Sebastián Armas
 * @brief Contrato unitario de V07 · Mis rutas (HU-25).
 */
import { beforeEach, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import { encodeLandmarkKey } from "@/lib/landmark-key";
import { deleteMyRoute, loadMyLandmarkOptions, loadMyRoute, loadMyRoutes, saveMyRoute } from "./my-routes";
import type { MyRouteInput } from "./my-routes";
vi.mock("../db/actor");

const session: Session = { accountId: 4, role: "rol_visitante" };
let calls: { statement: string; values: unknown[] }[] = [];
let answers: (Record<string, unknown>[] | Error)[] = [];

function result(rows: Record<string, unknown>[]): QueryResult {
  return { command: "SELECT", rowCount: rows.length, oid: 0, fields: [], rows: rows };
}

async function query(statement: string, values?: unknown[]): Promise<QueryResult> {
  calls.push({ statement: statement, values: values ?? [] });
  const answer = answers.shift() ?? [];
  if (answer instanceof Error) {
    throw answer;
  }
  return result(answer);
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

const KEY = { state: "Distrito Capital", municipality: "Libertador", name: "Murales de Catia" };
const CATEDRAL = { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Catedral de Caracas" };
const PANTEON = { state: "Distrito Capital", municipality: "Libertador", parish: "Altagracia", name: "Panteón Nacional" };
const CATEDRAL_OPTION = { value: encodeLandmarkKey(CATEDRAL), label: "Catedral de Caracas", detail: "Catedral · Libertador" };

async function routes(): Promise<void> {
  answers = [[{
    nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_ruta: "Murales de Catia", visibilidad: "pública",
    preferencia_transporte: "a pie", duracion_estimada: null, mejor_horario_inicio: null, nivel_dificultad: null, hitos: 3, recorridos: 2,
  }]];
  expect(await loadMyRoutes(session)).toEqual([{ key: KEY, visibility: "pública", landmarks: 3, journeys: 2 }]);
  expect(calls).toEqual([{ statement: "SELECT * FROM rutasvzla.fn_consultar_mis_rutas()", values: [] }]);
}
it("lista las rutas propias con sus hitos y sus recorridos", routes);

async function options(): Promise<void> {
  answers = [[{ nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_parroquia: "Catedral", nombre_hito: "Catedral de Caracas" }]];
  expect(await loadMyLandmarkOptions(session)).toEqual([CATEDRAL_OPTION]);
  expect(calls).toEqual([{ statement: "SELECT * FROM rutasvzla.fn_hitos_ruta_dinamica()", values: [] }]);
}
it("ofrece los hitos registrados para la secuencia", options);

async function detail(): Promise<void> {
  answers = [[{
    visibilidad: "privada", preferencia_transporte: "bicicleta", duracion_estimada: 150, mejor_horario_inicio: "09:00:00", nivel_dificultad: "media",
    hitos: [
      { orden: 1, tipo: "hito", estado: "Distrito Capital", municipio: "Libertador", parroquia: "Catedral", nombre: "Catedral de Caracas" },
      { orden: 2, tipo: "hito", estado: "Distrito Capital", municipio: "Libertador", parroquia: "Altagracia", nombre: "Panteón Nacional" },
    ],
  }]];
  expect(await loadMyRoute(session, KEY, [CATEDRAL_OPTION])).toEqual({
    key: KEY,
    landmarks: [CATEDRAL_OPTION, { value: encodeLandmarkKey(PANTEON), label: "Panteón Nacional", detail: "Altagracia · Libertador" }],
    transport: "bicicleta", visibility: "privada", durationMinutes: 150, bestStart: "09:00", difficulty: "media",
  });
  expect(calls).toEqual([{ statement: "SELECT * FROM rutasvzla.fn_consultar_mi_ruta($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Murales de Catia"] }]);
  answers = [[{ visibilidad: "pública", preferencia_transporte: "a pie", duracion_estimada: null, mejor_horario_inicio: null, nivel_dificultad: null, hitos: [] }]];
  expect(await loadMyRoute(session, KEY, [])).toMatchObject({ durationMinutes: null, bestStart: null, difficulty: null });
  answers = [Object.assign(new Error("no existe"), { code: "P0002" })];
  expect(await loadMyRoute(session, KEY, [])).toBeNull();
}
it("lee una ruta propia para editarla, o null si no es suya", detail);

const INPUT: MyRouteInput = {
  name: "Murales de Catia", landmarks: [CATEDRAL, PANTEON], transport: "a pie", visibility: "pública",
  durationMinutes: null, bestStart: null, difficulty: null,
};

const HITOS = JSON.stringify([
  { tipo: "hito", estado: "Distrito Capital", municipio: "Libertador", parroquia: "Catedral", nombre: "Catedral de Caracas" },
  { tipo: "hito", estado: "Distrito Capital", municipio: "Libertador", parroquia: "Altagracia", nombre: "Panteón Nacional" },
]);

async function registered(): Promise<void> {
  expect(await saveMyRoute(session, null, INPUT)).toEqual(KEY);
  expect(calls).toEqual([{
    statement: "CALL rutasvzla.sp_registrar_ruta_dinamica($1, $2, $3, $4, $5, $6, $7, $8, $9)",
    values: ["Distrito Capital", "Libertador", "Murales de Catia", "pública", "a pie", null, null, null, HITOS],
  }]);
}
it("registra la ruta con el estado y el municipio de su hito de origen", registered);

async function modified(): Promise<void> {
  const previous = { state: "Miranda", municipality: "Sucre", name: "Vieja" };
  await saveMyRoute(session, previous, { ...INPUT, durationMinutes: 90, bestStart: "08:30", difficulty: "baja" });
  expect(calls).toEqual([{
    statement: "CALL rutasvzla.sp_modificar_ruta_dinamica($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)",
    values: ["Miranda", "Sucre", "Vieja", "Distrito Capital", "Libertador", "Murales de Catia", "pública", "a pie", 90, "08:30", "baja", HITOS],
  }]);
  await deleteMyRoute(session, KEY);
  expect(calls[1]).toEqual({ statement: "CALL rutasvzla.sp_eliminar_ruta_dinamica($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Murales de Catia"] });
}
it("modifica la ruta con su clave anterior y la elimina", modified);
