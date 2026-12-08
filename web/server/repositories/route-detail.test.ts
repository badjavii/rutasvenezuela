/**
 * @file route-detail.test.ts
 * @author Sebastián Armas
 * @brief Contrato unitario del detalle de ruta V04 (cabecera, secuencia, HU-04, HU-05, VA-1, VA-3 y HU-21).
 */
import { beforeEach, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import type { ServiceFilters } from "@/server/routes/service-filters";
import { findRouteServices, hireGuide, loadRouteDetail, loadRouteGuides, loadRouteStops, loadRouteTiming, startTrip } from "./route-detail";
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
    { orden: 1, tipo: "hito", nombre: "Plaza Bolívar", estado: "Distrito Capital", municipio: "Libertador", parroquia: "Catedral", modalidad: null, latitud: 10.5, longitud: -66.9, distancia_m: null },
    { orden: 2, tipo: "parada", nombre: "Estación Capitolio", modalidad: "metro", latitud: 10.51, longitud: -66.9, distancia_m: 350 },
    { orden: 3, tipo: "parada", nombre: "Parada Baralt", modalidad: "autobús", latitud: 10.52, longitud: -66.9, distancia_m: 610 },
    { orden: 4, tipo: "hito", nombre: "Panteón Nacional", estado: "Distrito Capital", municipio: "Libertador", parroquia: "Altagracia", modalidad: null, latitud: 10.53, longitud: -66.9, distancia_m: 560 },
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
    { order: 1, kind: "hito", name: "Plaza Bolívar", detail: "Hito", distanceFromPrevious: null, position: { latitude: 10.5, longitude: -66.9 }, unavailable: false,
      landmark: { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Plaza Bolívar" } },
    { order: 2, kind: "parada", name: "Estación Capitolio", detail: "Parada · Metro", distanceFromPrevious: 350, position: { latitude: 10.51, longitude: -66.9 }, unavailable: false, landmark: null },
    { order: 3, kind: "parada", name: "Parada Baralt", detail: "Parada · Autobús", distanceFromPrevious: 610, position: { latitude: 10.52, longitude: -66.9 }, unavailable: true, landmark: null },
    { order: 4, kind: "hito", name: "Panteón Nacional", detail: "Hito", distanceFromPrevious: 560, position: { latitude: 10.53, longitude: -66.9 }, unavailable: false,
      landmark: { state: "Distrito Capital", municipality: "Libertador", parish: "Altagracia", name: "Panteón Nacional" } },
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

async function stops(): Promise<void> {
  answers = [[{
    orden: 2, codigo_terminal: "MC-1", nombre_parada: "Capitolio", modalidad: "metro", estado_parada: "activa",
    nombre_via: "Av. Universidad", numero_tramo: 2, estado_via: "habilitada", incidencias_activas: 1,
    incidencias_preliminares: 0, disponible_transbordo: true, tramos_conectados: 3,
    incidencias: [{ numero: 412, severidad: "medio", estado: "activa", narrativa: "Fuga", fecha_estimada: "2026-12-20", via: "Calle 2", tramo: 1, conectado: true }],
  }, {
    orden: 6, codigo_terminal: "MB-2", nombre_parada: "Baralt", modalidad: "autobús", estado_parada: "en mantenimiento",
    nombre_via: "Av. Baralt", numero_tramo: 3, estado_via: "cierre total por mantenimiento", incidencias_activas: 0,
    incidencias_preliminares: 0, disponible_transbordo: false, tramos_conectados: 0, incidencias: [],
  }]];
  expect(await loadRouteStops(session, key)).toEqual([
    { order: 2, code: "MC-1", name: "Capitolio", modality: "metro", road: "Av. Universidad", segment: 2, status: "activa", roadClosed: false, connectedSegments: 3,
      incidents: [{ number: 412, severity: "medio", status: "activa", narrative: "Fuga", estimatedResolution: "2026-12-20", road: "Calle 2", segment: 1, connected: true }] },
    { order: 6, code: "MB-2", name: "Baralt", modality: "autobús", road: "Av. Baralt", segment: 3, status: "en mantenimiento", roadClosed: true, connectedSegments: 0, incidents: [] },
  ]);
}
it("lista las paradas con su vía, su estado y sus incidencias", stops);

function timingRow(order: number, name: string, change: Record<string, unknown>): Record<string, unknown> {
  return { orden: order, nombre_hito: name, total_recorridos: 5, porcentaje_paso: "100.00", minutos_desde_anterior: null,
    abandonos: 0, hito_abandono: false, completados: 2, abandonados: 3, ...change };
}

async function timing(): Promise<void> {
  answers = [[
    timingRow(1, "H1", { abandonos: 2, hito_abandono: true }),
    timingRow(3, "H2", { porcentaje_paso: "60.00", minutos_desde_anterior: "30.00", abandonos: 1 }),
    timingRow(4, "H3", { porcentaje_paso: "40.00", minutos_desde_anterior: "27.50" }),
  ]];
  expect(await loadRouteTiming(session, key, { from: "2026-11-01", to: "", error: "" })).toEqual({
    summary: { started: 5, completed: 2, abandoned: 3 },
    landmarks: [
      { order: 1, name: "H1", passedRatio: 1, abandonedAfter: 2, minutesToNext: 30 },
      { order: 3, name: "H2", passedRatio: 0.6, abandonedAfter: 1, minutesToNext: 27.5 },
      { order: 4, name: "H3", passedRatio: 0.4, abandonedAfter: 0, minutesToNext: null },
    ],
  });
  expect(calls[0].values).toEqual(["Distrito Capital", "Libertador", "Ruta Fundacional", "2026-11-01", null]);
  calls = [];
  answers = [[]];
  expect((await loadRouteTiming(session, key, { from: "", to: "", error: "" })).summary.started).toBe(0);
  expect(await loadRouteTiming(session, key, { from: "2026-12-01", to: "2026-11-01", error: "La fecha inicial es posterior a la final." }))
    .toEqual({ summary: { started: 0, completed: 0, abandoned: 0 }, landmarks: [] });
  expect(calls.length).toBe(1);
}
it("lee los tiempos reales y pasa el tiempo al hito siguiente", timing);

async function guides(): Promise<void> {
  answers = [[{ rtn: "0187", codigo_licencia: "L-1", acreditacion: "vigente", anios_trayectoria: 6, tarifa_horaria: "12.50", idiomas: ["español", "inglés"], especialidades: ["historia"] }]];
  expect(await loadRouteGuides(session, key)).toEqual([
    { key: { rtn: "0187", license: "L-1" }, accreditation: "vigente", years: 6, languages: ["español", "inglés"], specialties: ["historia"], hourlyRate: 12.5 },
  ]);
  answers = [[{ p_nro_contratacion: 9 }]];
  expect(await hireGuide(session, key, { rtn: "0187", license: "L-1" }, "2026-12-10")).toBe(9);
  expect(calls[1]).toEqual({
    statement: "CALL rutasvzla.sp_contratar_guia($1, $2, $3, $4, $5, $6, NULL)",
    values: ["0187", "L-1", "Distrito Capital", "Libertador", "Ruta Fundacional", "2026-12-10"],
  });
}
it("lista los guías adscritos y contrata uno", guides);
