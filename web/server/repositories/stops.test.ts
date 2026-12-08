/**
 * @file stops.test.ts
 * @author Sebastián Armas
 * @brief Contrato unitario de V16 · Paradas (HU-16).
 */
import { beforeEach, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import { encodeLandmarkKey } from "@/lib/landmark-key";
import { deleteStop, loadStop, loadStopOptions, loadStops, saveStop } from "./stops";
import type { StopInput } from "./stops";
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
const PLAZA = { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Plaza Bolívar" };
const PANTEON = { state: "Distrito Capital", municipality: "Libertador", parish: "Altagracia", name: "Panteón Nacional" };

async function stops(): Promise<void> {
  answers = [[{
    codigo_terminal: "MB-URD-03", nombre_parada: "Parada Av. Urdaneta", modalidad: "autobús", estado_parada: "activa", numero_tramo: 3,
    nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_via: "Av. Urdaneta", tarifa_basica: "3.50", frecuencia_paso: 12, aforo_maximo: 60,
  }]];
  expect(await loadStops(session)).toEqual([
    { code: "MB-URD-03", name: "Parada Av. Urdaneta", modality: "autobús", road: "Av. Urdaneta", segment: 3, status: "activa", fare: 3.5, frequency: 12, capacity: 60 },
  ]);
  expect(calls).toEqual([{ statement: "SELECT * FROM rutasvzla.fn_consultar_paradas(NULL, NULL, NULL)", values: [] }]);
}
it("lista todas las paradas con su vía y su operación", stops);

async function options(): Promise<void> {
  answers = [
    [{ nombre_via: "Av. Urdaneta", nombre_estado: "Distrito Capital", nombre_municipio: "Libertador" }],
    [{ numero_tramo: 1 }, { numero_tramo: 2 }],
    [
      { tipo: "hito", nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_parroquia: "Catedral", nombre: "Plaza Bolívar" },
      { tipo: "parada", nombre: "Otra parada" },
    ],
  ];
  const found = await loadStopOptions(session);
  expect(calls.map(statementOf)).toEqual([
    "SELECT * FROM rutasvzla.fn_consultar_vias(NULL, NULL)",
    "SELECT * FROM rutasvzla.fn_consultar_tramos($1, $2, $3)",
    "SELECT * FROM rutasvzla.fn_elementos_ruta_fija()",
  ]);
  expect(found.roads).toEqual([{ road: URDANETA, segments: [1, 2] }]);
  expect(found.landmarks).toEqual([{ value: encodeLandmarkKey(PLAZA), label: "Plaza Bolívar", detail: "Catedral · Libertador" }]);
}
it("ofrece las vías con sus tramos y los hitos para elegir los cercanos", options);

function statementOf(call: { statement: string }): string {
  return call.statement;
}

const DETAIL = {
  codigo_terminal: "MB-URD-03", nombre_parada: "Parada Av. Urdaneta", modalidad: "autobús", tarifa_basica: "3.50",
  nivel_adecuacion: "alta", estado_parada: "activa", frecuencia_paso: 12, aforo_maximo: 60, equipamiento: ["taquilla"],
  latitud: "10.506000", longitud: "-66.914000", elevacion: "910.00",
  nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_via: "Av. Urdaneta", numero_tramo: 3,
  horarios: [
    { dia: "lunes", apertura: "05:30:00", cierre: "21:00:00" },
    { dia: "martes", apertura: "05:30:00", cierre: "21:00:00" },
    { dia: "sábado", apertura: "07:00:00", cierre: "19:00:00" },
  ],
  hitos_cercanos: [{ estado: "Distrito Capital", municipio: "Libertador", parroquia: "Catedral", hito: "Plaza Bolívar" }],
  rutas: [],
};

async function detail(): Promise<void> {
  answers = [[DETAIL]];
  expect(await loadStop(session, "MB-URD-03")).toEqual({
    code: "MB-URD-03", name: "Parada Av. Urdaneta", modality: "autobús", status: "activa", fare: "3,50", frequency: "12", capacity: "60",
    adequacy: "alta",
    schedule: [{ days: ["lunes", "martes"], opens: "05:30", closes: "21:00" }, { days: ["sábado"], opens: "07:00", closes: "19:00" }],
    equipment: ["taquilla"], road: URDANETA, segment: 3, latitude: "10.506000", longitude: "-66.914000", elevation: "910.00",
    nearby: [{ value: encodeLandmarkKey(PLAZA), label: "Plaza Bolívar", detail: "Catedral · Libertador" }],
  });
  expect(calls).toEqual([{ statement: "SELECT * FROM rutasvzla.fn_consultar_parada($1)", values: ["MB-URD-03"] }]);
  answers = [[]];
  expect(await loadStop(session, "NO")).toBeNull();
}
it("lee la parada para editarla, o null si no existe", detail);

const INPUT: StopInput = {
  code: "MB-URD-04", name: "Parada nueva", modality: "autobús", status: "activa", fare: 3.5, frequency: 12, capacity: 60, adequacy: "media",
  equipment: ["vigilancia"], latitude: 10.5, longitude: -66.9, elevation: 900, segment: { road: URDANETA, number: 2 },
  schedule: [{ day: "lunes", opens: "05:30", closes: "21:00" }], nearby: [PANTEON],
};

const OPERATION = ["Parada nueva", "autobús", 3.5, "media", "activa", 12, 60, ["vigilancia"], 10.5, -66.9, 900,
  "Distrito Capital", "Libertador", "Av. Urdaneta", 2, ["lunes"], ["05:30"], ["21:00"]];

async function registered(): Promise<void> {
  await saveStop(session, null, INPUT);
  expect(calls).toEqual([
    { statement: "CALL rutasvzla.sp_registrar_parada($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19)", values: ["MB-URD-04", ...OPERATION] },
    { statement: "CALL rutasvzla.sp_agregar_hito_cercano($1, $2, $3, $4, $5)", values: ["MB-URD-04", "Distrito Capital", "Libertador", "Altagracia", "Panteón Nacional"] },
  ]);
}
it("registra la parada y sus hitos cercanos en una transacción", registered);

async function modified(): Promise<void> {
  answers = [[DETAIL]];
  await saveStop(session, "MB-URD-03", INPUT);
  expect(calls).toEqual([
    { statement: "SELECT * FROM rutasvzla.fn_consultar_parada($1)", values: ["MB-URD-03"] },
    { statement: "CALL rutasvzla.sp_modificar_parada($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20)", values: ["MB-URD-03", "MB-URD-04", ...OPERATION] },
    { statement: "CALL rutasvzla.sp_quitar_hito_cercano($1, $2, $3, $4, $5)", values: ["MB-URD-04", "Distrito Capital", "Libertador", "Catedral", "Plaza Bolívar"] },
    { statement: "CALL rutasvzla.sp_agregar_hito_cercano($1, $2, $3, $4, $5)", values: ["MB-URD-04", "Distrito Capital", "Libertador", "Altagracia", "Panteón Nacional"] },
  ]);
}
it("modifica la parada y solo cambia los hitos cercanos que se quitaron o agregaron", modified);

async function removed(): Promise<void> {
  await deleteStop(session, "MB-URD-03");
  expect(calls).toEqual([{ statement: "CALL rutasvzla.sp_eliminar_parada($1)", values: ["MB-URD-03"] }]);
}
it("elimina la parada", removed);
