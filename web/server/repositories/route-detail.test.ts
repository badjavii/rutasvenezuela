/**
 * @file route-detail.test.ts
 * @author Sebastián Armas
 * @brief Contrato unitario del detalle de ruta V04 (cabecera, secuencia, HU-04 y HU-21).
 */
import { beforeEach, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import type { ServiceFilters } from "@/server/routes/service-filters";
import { findRouteServices, loadRouteDetail, startTrip } from "./route-detail";
vi.mock("../db/actor");

const session: Session = { accountId: 7, role: "rol_visitante" };
const key = { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional" };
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

function notFound(): Error {
  return Object.assign(new Error("No hay una ruta"), { code: "P0002" });
}

const DETAIL = {
  tipo_ruta: "fija",
  duracion_estimada: 200,
  mejor_horario_inicio: "08:00:00",
  nivel_dificultad: "baja",
  categorias: ["Histórico", "Museo"],
  calificacion_promedio: "4.5",
  evaluaciones: 2,
  guias: ["0187-2214"],
  pasos: [
    { orden: 1, tipo: "hito", nombre: "Plaza Bolívar", modalidad: null, latitud: 10.5, longitud: -66.9, distancia_m: null },
    { orden: 2, tipo: "parada", nombre: "Estación Capitolio", modalidad: "metro", latitud: 10.51, longitud: -66.9, distancia_m: 350 },
    { orden: 3, tipo: "parada", nombre: "Parada Baralt", modalidad: "autobús", latitud: 10.52, longitud: -66.9, distancia_m: 610 },
    { orden: 4, tipo: "hito", nombre: "Panteón Nacional", modalidad: null, latitud: 10.53, longitud: -66.9, distancia_m: 560 },
  ],
};

async function detail(): Promise<void> {
  answers = [[DETAIL], [{ orden: 2, disponible_transbordo: true }, { orden: 3, disponible_transbordo: false }]];
  const found = await loadRouteDetail(session, key);
  expect(calls).toEqual([
    { statement: "SELECT * FROM rutasvzla.fn_detalle_ruta($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Ruta Fundacional"] },
    { statement: "SELECT * FROM rutasvzla.fn_paradas_transbordo($1, $2, $3)", values: ["Distrito Capital", "Libertador", "Ruta Fundacional"] },
  ]);
  expect(found?.overview).toEqual({
    key: key,
    kind: "fija",
    categories: ["Histórico", "Museo"],
    durationMinutes: 200,
    bestStart: "08:00",
    difficulty: "baja",
    rating: 4.5,
    ratingCount: 2,
    guides: ["RTN 0187-2214"],
  });
  expect(found?.stops).toBe(2);
  expect(found?.steps).toEqual([
    { order: 1, kind: "hito", name: "Plaza Bolívar", detail: "Hito", distanceFromPrevious: null, position: { latitude: 10.5, longitude: -66.9 }, unavailable: false },
    { order: 2, kind: "parada", name: "Estación Capitolio", detail: "Parada · Metro", distanceFromPrevious: 350, position: { latitude: 10.51, longitude: -66.9 }, unavailable: false },
    { order: 3, kind: "parada", name: "Parada Baralt", detail: "Parada · Autobús", distanceFromPrevious: 610, position: { latitude: 10.52, longitude: -66.9 }, unavailable: true },
    { order: 4, kind: "hito", name: "Panteón Nacional", detail: "Hito", distanceFromPrevious: 560, position: { latitude: 10.53, longitude: -66.9 }, unavailable: false },
  ]);
}
it("arma la cabecera y la secuencia, y marca las paradas sin transbordo", detail);

async function hidden(): Promise<void> {
  answers = [notFound()];
  expect(await loadRouteDetail(session, key)).toBeNull();
}
it("responde null si la ruta no existe o es ajena", hidden);

async function failure(): Promise<void> {
  answers = [Object.assign(new Error("caída"), { code: "08006" })];
  await expect(loadRouteDetail(session, key)).rejects.toThrow("caída");
}
it("no oculta otros errores del gestor", failure);

function filters(change: Partial<ServiceFilters>): ServiceFilters {
  return { typology: "gastronómico", origin: "inicio", mode: "a pie", position: null, needsPosition: false, ...change };
}

async function services(): Promise<void> {
  answers = [[{
    rif_juridico: "J-1", razon_social: "Arepera", punto_cercano: "Estación Capitolio", tipo_punto: "parada",
    distancia_m: "520.0", tiempo_min: "6.24",
    horario: [
      { dia: "lunes", apertura: "07:00:00", cierre: "15:00:00" },
      { dia: "martes", apertura: "07:00:00", cierre: "15:00:00" },
      { dia: "domingo", apertura: "08:00:00", cierre: "13:00:00" },
    ],
  }]];
  expect(await findRouteServices(session, key, filters({}))).toEqual([{
    rif: "J-1", name: "Arepera", near: "Estación Capitolio", nearKind: "parada",
    schedule: [
      { days: ["lunes", "martes"], opens: "07:00", closes: "15:00" },
      { days: ["domingo"], opens: "08:00", closes: "13:00" },
    ],
    distance: 520, minutes: 6.24,
  }]);
  answers = [[]];
  await findRouteServices(session, key, filters({ origin: "posicion", mode: "bicicleta", position: { latitude: 10.5, longitude: -66.9 } }));
  expect(calls).toEqual([
    { statement: "SELECT * FROM rutasvzla.fn_servicios_en_ruta($1, $2, $3, $4, $5, $6, $7)", values: ["Distrito Capital", "Libertador", "Ruta Fundacional", "gastronómico", "a pie", null, null] },
    { statement: "SELECT * FROM rutasvzla.fn_servicios_en_ruta($1, $2, $3, $4, $5, $6, $7)", values: ["Distrito Capital", "Libertador", "Ruta Fundacional", "gastronómico", "bicicleta", 10.5, -66.9] },
  ]);
}
it("lista los servicios desde el inicio o desde la posición actual", services);

async function withoutPosition(): Promise<void> {
  expect(await findRouteServices(session, key, filters({ origin: "posicion", needsPosition: true }))).toEqual([]);
  expect(calls).toEqual([]);
}
it("no consulta los servicios mientras falta la posición", withoutPosition);

async function start(): Promise<void> {
  answers = [[{ p_id_recorrido: 41 }]];
  expect(await startTrip(session, key)).toBe(41);
  expect(calls).toEqual([
    { statement: "CALL rutasvzla.sp_iniciar_recorrido($1, $2, $3, NULL)", values: ["Distrito Capital", "Libertador", "Ruta Fundacional"] },
  ]);
}
it("inicia el recorrido con la ruta elegida", start);
