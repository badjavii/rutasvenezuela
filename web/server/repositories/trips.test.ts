/**
 * @file trips.test.ts
 * @author Sebastián Armas
 * @brief Contrato unitario de Mis recorridos V06 (HU-21).
 */
import { beforeEach, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import { finishTrip, loadActiveTrips, loadMyTrips, passLandmark } from "./trips";
vi.mock("../db/actor");

const session: Session = { accountId: 7, role: "rol_visitante" };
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

function trip(id: number, name: string, change: Record<string, unknown>): Record<string, unknown> {
  return {
    id_recorrido: id, nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_ruta: name,
    fecha_hora_inicio: new Date(2026, 11, 5, 8, 12, 0), fecha_hora_fin: null, estado_recorrido: null,
    pasos: 1, tipo_ruta: "fija", total_hitos: 3, segundos_transcurridos: 3984, ...change,
  };
}

const ROWS = [
  trip(12, "Ruta Fundacional", {}),
  trip(9, "Paseo", { tipo_ruta: "dinámica", fecha_hora_inicio: "2026-11-20 09:00:00", fecha_hora_fin: "2026-11-20 10:00:00", estado_recorrido: "completado", pasos: 2, total_hitos: 2, segundos_transcurridos: null }),
  trip(5, "Ruta Fundacional", { fecha_hora_inicio: new Date(2026, 9, 18, 9, 0, 0), fecha_hora_fin: new Date(2026, 9, 18, 11, 0, 0), estado_recorrido: "abandonado", segundos_transcurridos: null }),
];

async function history(): Promise<void> {
  answers = [ROWS];
  const trips = await loadMyTrips(session);
  expect(calls[0].statement).toBe("SELECT * FROM rutasvzla.fn_consultar_mis_recorridos()");
  expect(trips[0]).toEqual({
    id: 12, route: { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional" },
    startedAt: "2026-12-05 08:12:00", finishedAt: null, status: null, passed: 1, total: 3, kind: "fija", elapsedSeconds: 3984,
  });
  expect(trips[1].kind).toBe("dinámica");
  expect(trips[1].finishedAt).toBe("2026-11-20 10:00:00");
  expect(trips[2].status).toBe("abandonado");
}
it("lee el historial con fechas en hora del gestor", history);

const LANDMARK_ROWS = [
  { orden: 1, nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_parroquia: "Catedral", nombre_hito: "Plaza Bolívar", fecha_hora_paso: new Date(2026, 11, 5, 8, 14, 0) },
  { orden: 3, nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_parroquia: "Catedral", nombre_hito: "Catedral", fecha_hora_paso: null },
];

const DETOUR_STATEMENT = "SELECT * FROM rutasvzla.fn_desvios_ruta($1, $2, $3, $4)";

function affected(road: string, segment: number, change: Record<string, unknown>): Record<string, unknown> {
  return {
    estado_tramo: "Distrito Capital", municipio_tramo: "Libertador", nombre_via: road, numero_tramo: segment,
    incidencias_activas: 1, incidencias_preliminares: 0, aviso: "desvío", modo: "a pie", incidencias: [], conectados: [],
    ...change,
  };
}

const URDANETA_INCIDENTS = [
  { numero: 398, severidad: "crítico", estado: "activa", narrativa: "Hundimiento de calzada." },
  { numero: 415, severidad: "bajo", estado: "preliminar", narrativa: "Semáforo dañado." },
];

const URDANETA_CONNECTED = [
  { estado: "Distrito Capital", municipio: "Libertador", via: "Av. Sur 4", tramo: 2, via_cerrada: false, permite_modo: true, incidencia: { numero: 377, narrativa: "Alumbrado caído." } },
  { estado: "Distrito Capital", municipio: "Libertador", via: "Av. Urdaneta", tramo: 2, via_cerrada: false, permite_modo: true, incidencia: null },
  { estado: "Distrito Capital", municipio: "Libertador", via: "Viaducto", tramo: 1, via_cerrada: true, permite_modo: false, incidencia: null },
];

const DETOUR_ROWS = [
  affected("Av. Universidad", 4, { incidencias_activas: 0, incidencias_preliminares: 1, aviso: "informativo",
    incidencias: [{ numero: 415, severidad: "bajo", estado: "preliminar", narrativa: "Semáforo dañado." }] }),
  affected("Av. Urdaneta", 3, { incidencias: URDANETA_INCIDENTS, conectados: URDANETA_CONNECTED, via_desvio: "Av. Urdaneta", tramo_desvio: 2 }),
];

async function active(): Promise<void> {
  answers = [ROWS];
  const trips = await loadMyTrips(session);
  calls = [];
  answers = [LANDMARK_ROWS, [], DETOUR_ROWS, []];
  const found = await loadActiveTrips(session, trips, "a pie");
  expect(calls).toEqual([
    { statement: "SELECT * FROM rutasvzla.fn_consultar_mi_recorrido($1)", values: [12] },
    { statement: "SAVEPOINT desvio", values: [] },
    { statement: DETOUR_STATEMENT, values: ["Distrito Capital", "Libertador", "Ruta Fundacional", "a pie"] },
    { statement: "RELEASE SAVEPOINT desvio", values: [] },
  ]);
  expect(found).toHaveLength(1);
  expect(found[0].previousTripDate).toBe("2026-10-18");
  expect(found[0].elapsedSeconds).toBe(3984);
  expect(found[0].landmarks).toEqual([
    { key: { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Plaza Bolívar" }, order: 1, name: "Plaza Bolívar", passedAt: "2026-12-05 08:14:00" },
    { key: { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Catedral" }, order: 3, name: "Catedral", passedAt: null },
  ]);
  expect(found[0].detours).toEqual([
    {
      incident: { number: 415, severity: "bajo", status: "preliminar", narrative: "Semáforo dañado.", road: "Av. Universidad", segment: 4 },
      mode: "a pie", modeFromRoute: false, options: [],
    },
    {
      incident: { number: 398, severity: "crítico", status: "activa", narrative: "Hundimiento de calzada.", road: "Av. Urdaneta", segment: 3 },
      mode: "a pie",
      modeFromRoute: false,
      options: [
        { road: "Av. Sur 4", segment: 2, activeIncident: { number: 377, narrative: "Alumbrado caído." }, allowsMode: true, roadClosed: false },
        { road: "Av. Urdaneta", segment: 2, activeIncident: null, allowsMode: true, roadClosed: false },
        { road: "Viaducto", segment: 1, activeIncident: null, allowsMode: false, roadClosed: true },
      ],
    },
  ]);
}
it("arma los recorridos en curso con sus hitos, el recorrido anterior y los desvíos de la ruta", active);

async function dynamicRoute(): Promise<void> {
  answers = [[trip(20, "Paseo", { tipo_ruta: "dinámica" })]];
  const trips = await loadMyTrips(session);
  calls = [];
  answers = [[], [], [affected("Calle R", 2, { modo: "bicicleta", incidencias: [URDANETA_INCIDENTS[0]] })], []];
  const found = await loadActiveTrips(session, trips, "a pie");
  expect(calls[2]).toEqual({ statement: DETOUR_STATEMENT, values: ["Distrito Capital", "Libertador", "Paseo", null] });
  expect(found[0].detours[0].mode).toBe("bicicleta");
  expect(found[0].detours[0].modeFromRoute).toBe(true);
}
it("en una ruta dinámica el desvío usa la preferencia de la ruta", dynamicRoute);

async function hiddenRoute(): Promise<void> {
  answers = [[trip(21, "Ajena", { tipo_ruta: "dinámica" })]];
  const trips = await loadMyTrips(session);
  calls = [];
  answers = [[], [], Object.assign(new Error("no visible"), { code: "P0002" }), []];
  const found = await loadActiveTrips(session, trips, "a pie");
  expect(calls[3]).toEqual({ statement: "ROLLBACK TO SAVEPOINT desvio", values: [] });
  expect(found[0].detours).toEqual([]);
}
it("sin desvíos si la ruta dejó de ser visible después de iniciar el recorrido", hiddenRoute);

async function noneActive(): Promise<void> {
  expect(await loadActiveTrips(session, [], "a pie")).toEqual([]);
  expect(calls).toEqual([]);
}
it("no consulta hitos si no hay recorridos en curso", noneActive);

async function changes(): Promise<void> {
  await passLandmark(session, 12, { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Catedral" });
  await finishTrip(session, 12, "completado");
  expect(calls).toEqual([
    { statement: "CALL rutasvzla.sp_registrar_paso($1, $2, $3, $4, $5)", values: [12, "Distrito Capital", "Libertador", "Catedral", "Catedral"] },
    { statement: "CALL rutasvzla.sp_terminar_recorrido($1, $2)", values: [12, "completado"] },
  ]);
}
it("registra pasos y termina recorridos con la sesión del visitante", changes);
