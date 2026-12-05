/**
 * @file fixed-routes.test.ts
 * @author Sebastián Armas
 * @brief Contrato unitario de Rutas fijas V17 (HU-17 y HU-28).
 */
import { beforeEach, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import { encodeGuideKey } from "@/lib/guide-key";
import { encodeRouteElement } from "@/lib/route-element";
import { deleteFixedRoute, loadFixedRoute, loadFixedRouteOptions, loadFixedRoutes, saveFixedRoute } from "./fixed-routes";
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

const PLAZA = { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Plaza Bolívar" };
const PANTEON = { state: "Distrito Capital", municipality: "Libertador", parish: "Altagracia", name: "Panteón Nacional" };
const PLAZA_VALUE = encodeRouteElement({ kind: "hito", landmark: PLAZA });
const STOP_VALUE = encodeRouteElement({ kind: "parada", terminalCode: "MET-L1-CAP" });
const GUIDE_A = { rtn: "0187-2214", license: "LIC-DC-5530" };
const GUIDE_B = { rtn: "0233-9051", license: "LIC-DC-6102" };
const KEY = { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional" };

async function list(): Promise<void> {
  answers = [[{ nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_ruta: "Ruta Fundacional", hitos: 5, paradas: 3, guias: 2 }]];
  expect(await loadFixedRoutes(session)).toEqual([{ key: KEY, steps: 8, guides: 2 }]);
  expect(calls[0].statement).toBe("SELECT * FROM rutasvzla.fn_consultar_rutas_fijas()");
}
it("lista las rutas fijas con sus pasos y guías", list);

const OPTION_ROWS = [
  { tipo: "hito", nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_parroquia: "Catedral", nombre: "Plaza Bolívar", codigo_terminal: null, modalidad: null },
  { tipo: "parada", nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_parroquia: null, nombre: "Estación Capitolio", codigo_terminal: "MET-L1-CAP", modalidad: "metro" },
];
const GUIDE_ROWS = [{ rtn: "0187-2214", codigo_licencia: "LIC-DC-5530", idiomas: ["español", "inglés"] }];

async function options(): Promise<void> {
  answers = [OPTION_ROWS, GUIDE_ROWS];
  expect(await loadFixedRouteOptions(session)).toEqual({
    elements: [
      { value: PLAZA_VALUE, label: "Plaza Bolívar", detail: "Catedral · Libertador", kind: "Hito" },
      { value: STOP_VALUE, label: "Estación Capitolio", detail: "MET-L1-CAP · metro", kind: "Parada" },
    ],
    guides: [{ value: encodeGuideKey(GUIDE_A), label: "RTN 0187-2214", detail: "LIC-DC-5530 · español, inglés" }],
  });
  expect(calls.map(statementOf)).toEqual(["SELECT * FROM rutasvzla.fn_elementos_ruta_fija()", "SELECT * FROM rutasvzla.fn_consultar_guias()"]);
}
it("ofrece hitos, paradas y guías registrados", options);

function statementOf(call: { statement: string }): string {
  return call.statement;
}

async function detail(): Promise<void> {
  answers = [OPTION_ROWS, GUIDE_ROWS];
  const found = await loadFixedRouteOptions(session);
  calls = [];
  answers = [[{
    duracion_estimada: 200, mejor_horario_inicio: "08:00:00", nivel_dificultad: "baja",
    secuencia: [
      { orden: 1, tipo: "hito", estado: PLAZA.state, municipio: PLAZA.municipality, parroquia: PLAZA.parish, nombre: PLAZA.name },
      { orden: 2, tipo: "parada", codigo: "MET-L1-CAP" },
      { orden: 3, tipo: "hito", estado: PANTEON.state, municipio: PANTEON.municipality, parroquia: PANTEON.parish, nombre: PANTEON.name },
    ],
    guias: [{ rtn: "0187-2214", codigo_licencia: "LIC-DC-5530", acreditacion: "nacional" }],
  }]];
  const route = await loadFixedRoute(session, KEY, found);
  expect(calls[0]).toEqual({ statement: "SELECT * FROM rutasvzla.fn_consultar_ruta_fija($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Ruta Fundacional"] });
  expect(route).toEqual({
    key: KEY,
    elements: [found.elements[0], found.elements[1], { value: encodeRouteElement({ kind: "hito", landmark: PANTEON }), label: "Panteón Nacional", detail: "", kind: "Hito" }],
    durationMinutes: 200,
    bestStart: "08:00",
    difficulty: "baja",
    guides: [found.guides[0]],
  });
}
it("arma la ruta para editar con las etiquetas de sus elementos y guías", detail);

async function missing(): Promise<void> {
  vi.mocked(withActor).mockRejectedValueOnce(Object.assign(new Error("no existe"), { code: "P0002" }));
  expect(await loadFixedRoute(session, KEY, { elements: [], guides: [] })).toBeNull();
}
it("una ruta que no existe no se edita", missing);

const INPUT = {
  name: "Ruta Fundacional",
  durationMinutes: 200,
  bestStart: "08:00",
  difficulty: "baja",
  elements: [{ kind: "hito" as const, landmark: PLAZA }, { kind: "parada" as const, terminalCode: "MET-L1-CAP" }, { kind: "hito" as const, landmark: PANTEON }],
  guides: [GUIDE_A, GUIDE_B],
};
const SEQUENCE = JSON.stringify([
  { tipo: "hito", estado: PLAZA.state, municipio: PLAZA.municipality, parroquia: PLAZA.parish, nombre: PLAZA.name },
  { tipo: "parada", codigo: "MET-L1-CAP" },
  { tipo: "hito", estado: PANTEON.state, municipio: PANTEON.municipality, parroquia: PANTEON.parish, nombre: PANTEON.name },
]);

async function create(): Promise<void> {
  expect(await saveFixedRoute(session, null, INPUT)).toEqual(KEY);
  expect(calls).toEqual([
    { statement: "CALL rutasvzla.sp_registrar_ruta_fija($1, $2, $3, $4, $5, $6, $7)", values: ["Distrito Capital", "Libertador", "Ruta Fundacional", 200, "08:00", "baja", SEQUENCE] },
    { statement: "CALL rutasvzla.sp_adscribir_guia($1, $2, $3, $4, $5)", values: ["0187-2214", "LIC-DC-5530", "Distrito Capital", "Libertador", "Ruta Fundacional"] },
    { statement: "CALL rutasvzla.sp_adscribir_guia($1, $2, $3, $4, $5)", values: ["0233-9051", "LIC-DC-6102", "Distrito Capital", "Libertador", "Ruta Fundacional"] },
  ]);
}
it("registra la ruta con el estado y municipio del origen y adscribe sus guías", create);

async function update(): Promise<void> {
  answers = [[], [{ guias: [{ rtn: "0233-9051", codigo_licencia: "LIC-DC-6102" }, { rtn: "0302-1188", codigo_licencia: "LIC-MI-0471" }] }]];
  const previous = { state: "Distrito Capital", municipality: "Libertador", name: "Ruta vieja" };
  await saveFixedRoute(session, previous, INPUT);
  expect(calls).toEqual([
    {
      statement: "CALL rutasvzla.sp_modificar_ruta_fija($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)",
      values: ["Distrito Capital", "Libertador", "Ruta vieja", "Distrito Capital", "Libertador", "Ruta Fundacional", 200, "08:00", "baja", SEQUENCE],
    },
    { statement: "SELECT guias FROM rutasvzla.fn_consultar_ruta_fija($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Ruta Fundacional"] },
    { statement: "CALL rutasvzla.sp_quitar_adscripcion($1, $2, $3, $4, $5)", values: ["0302-1188", "LIC-MI-0471", "Distrito Capital", "Libertador", "Ruta Fundacional"] },
    { statement: "CALL rutasvzla.sp_adscribir_guia($1, $2, $3, $4, $5)", values: ["0187-2214", "LIC-DC-5530", "Distrito Capital", "Libertador", "Ruta Fundacional"] },
  ]);
}
it("modifica la ruta y solo cambia las adscripciones que difieren", update);

async function remove(): Promise<void> {
  await deleteFixedRoute(session, KEY);
  expect(calls).toEqual([{ statement: "CALL rutasvzla.sp_eliminar_ruta_fija($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Ruta Fundacional"] }]);
}
it("elimina la ruta con la sesión del administrador", remove);
