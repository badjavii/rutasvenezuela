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

async function active(): Promise<void> {
  answers = [ROWS];
  const trips = await loadMyTrips(session);
  calls = [];
  answers = [[
    { orden: 1, nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_parroquia: "Catedral", nombre_hito: "Plaza Bolívar", fecha_hora_paso: new Date(2026, 11, 5, 8, 14, 0) },
    { orden: 3, nombre_estado: "Distrito Capital", nombre_municipio: "Libertador", nombre_parroquia: "Catedral", nombre_hito: "Catedral", fecha_hora_paso: null },
  ]];
  const found = await loadActiveTrips(session, trips);
  expect(calls).toEqual([{ statement: "SELECT * FROM rutasvzla.fn_consultar_mi_recorrido($1)", values: [12] }]);
  expect(found).toHaveLength(1);
  expect(found[0].previousTripDate).toBe("2026-10-18");
  expect(found[0].elapsedSeconds).toBe(3984);
  expect(found[0].landmarks).toEqual([
    { key: { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Plaza Bolívar" }, order: 1, name: "Plaza Bolívar", passedAt: "2026-12-05 08:14:00" },
    { key: { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Catedral" }, order: 3, name: "Catedral", passedAt: null },
  ]);
}
it("arma los recorridos en curso con sus hitos y el recorrido anterior de la ruta", active);

async function noneActive(): Promise<void> {
  expect(await loadActiveTrips(session, [])).toEqual([]);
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
