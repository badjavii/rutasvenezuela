/**
 * @file heritage-operations.test.ts
 * @author Javier Otero
 * @brief Pruebas unitarias de los contratos Repository para las 28 rutinas nuevas.
 * @note withActor se sustituye por un cliente simulado; la autorización real
 * se verifica en las pruebas SQL. No se crean sesiones de producción.
 */
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import { withActor } from "../db/actor";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import * as heritage from "./heritage";
import * as spatial from "./spatial";
import * as incidents from "./incidents";
import * as evaluations from "./evaluations";
import * as reports from "./reports";

vi.mock("../db/actor");

const admin: Session = { accountId: 1, role: "rol_administrador" };
const visitor: Session = { accountId: 2, role: "rol_visitante" };
const officer: Session = { accountId: 3, role: "rol_funcionario" };
const entity: Session = { accountId: 4, role: "rol_ente" };
const key = { state: "Miranda", municipality: "Chacao", parish: "Chacao", name: "Hito" };
const route = { state: "Miranda", municipality: "Chacao", name: "Ruta" };
const landmark = { key: key, description: "Demo", freeAccess: false, status: "disponible", height: null, latitude: 10, longitude: -66, elevation: 870, categories: ["Museo"], schedules: [{ day: "lunes", opens: "09:00", closes: "17:00" }], segment: null };
const resource = { id: 7, format: "glb", version: "1", sizeMb: 2, storagePath: "demo.glb", description: "Demo" };
const point = { latitude: 10, longitude: -66, altitude: 2, azimuth: 0, inclination: 0, rotation: 0, activationRadius: 15, scale: 1 };
const anchor = { point: point, resourceId: 7, links: ["https://example.org"] };
const rating = { experience: 5, safety: 4, opinion: "Demo" };
const calls: { text: string; values: unknown[] | undefined; role: string }[] = [];
let rows: Record<string, unknown>[] = [];
let role = "";
let failure: Error | null = null;

async function query(text: string, values?: unknown[]): Promise<QueryResult> {
  calls.push({ text: text, values: values, role: role });
  if (failure !== null) throw failure;
  return { command: "", rowCount: rows.length, oid: 0, fields: [], rows: rows };
}
function release(): void {}
const client: DatabaseClient = { query: query, release: release };
async function execute<Result>(session: Session, operation: ActorOperation<Result>): Promise<Result> {
  role = session.role;
  return operation(client);
}
function reset(): void {
  calls.length = 0;
  rows = [];
  failure = null;
  vi.mocked(withActor).mockImplementation(execute);
}
beforeEach(reset);

function sql(name: string, args: string, type = "CALL"): string {
  return type + " rutasvzla." + name + "(" + args + ")";
}
function statements(): string[] {
  function text(call: { text: string }): string { return call.text; }
  return calls.map(text);
}

/** @brief HU-10/11 y HU-01: verificar las diez invocaciones de hitos y categorías. */
async function heritageContract(): Promise<void> {
  // Arrange: catálogo ficticio y clave compuesta.
  rows = [{ denominacion: "Museo" }];
  expect(await heritage.listCategories(admin)).toEqual(["Museo"]);
  rows = [];
  // Act: invocar operaciones de escritura y lectura.
  await heritage.createCategory(admin, "Museo");
  await heritage.updateCategory(admin, "Museo", "Arte");
  await heritage.deleteCategory(admin, "Arte");
  await heritage.listLandmarks(admin);
  await heritage.createLandmark(admin, landmark);
  await heritage.updateLandmark(admin, key, landmark);
  await heritage.deleteLandmark(admin, key);
  rows = [{ result: { nombre_hito: "Hito" } }];
  expect(await heritage.getLandmark(admin, key)).toEqual(rows[0].result);
  await heritage.getLandmarkProfile(visitor, key);
  // Assert: firmas, orden de parámetros y sesión entregada.
  expect(statements()).toEqual([
    sql("fn_consultar_categorias", "", "SELECT * FROM"), sql("sp_registrar_categoria", "$1"),
    sql("sp_modificar_categoria", "$1, $2"), sql("sp_eliminar_categoria", "$1"),
    sql("fn_consultar_hitos", "", "SELECT * FROM"),
    sql("sp_registrar_hito", "$1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12::varchar[], $13::jsonb, $14::jsonb"),
    sql("sp_modificar_hito", "$1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16::varchar[], $17::jsonb, $18::jsonb"),
    sql("sp_eliminar_hito", "$1, $2, $3, $4"),
    "SELECT rutasvzla.fn_consultar_hito($1, $2, $3, $4) AS result",
    "SELECT rutasvzla.fn_ficha_hito($1, $2, $3, $4) AS result"
  ]);
  expect(calls[5].values).toEqual(["Miranda","Chacao","Chacao","Hito","Demo",false,"disponible",null,10,-66,870,["Museo"],JSON.stringify([{dia_semana:"lunes",hora_apertura:"09:00",hora_cierre:"17:00"}]),null]);
  expect(calls[9].role).toBe("rol_visitante");
}

/** @brief HU-13/14: verificar las nueve operaciones de anclajes y recursos. */
async function spatialContract(): Promise<void> {
  await spatial.listResources(admin);
  await spatial.createResource(admin, resource);
  await spatial.updateResource(admin, 6, resource);
  await spatial.deleteResource(admin, 6);
  rows = [{ result: [] }];
  expect(await spatial.listResourceUses(admin, 7)).toEqual([]);
  await spatial.listAnchors(admin, key);
  await spatial.createAnchor(admin, key, anchor);
  await spatial.updateAnchor(admin, key, point, anchor);
  await spatial.deleteAnchor(admin, key, point);
  expect(statements()).toEqual([
    sql("fn_consultar_recursos_3d", "", "SELECT * FROM"),sql("sp_registrar_recurso_3d","$1, $2, $3, $4, $5, $6"),
    sql("sp_modificar_recurso_3d","$1, $2, $3, $4, $5, $6, $7"),sql("sp_eliminar_recurso_3d","$1"),
    "SELECT rutasvzla.fn_consultar_usos_recurso_3d($1) AS result",
    "SELECT rutasvzla.fn_consultar_anclajes($1, $2, $3, $4) AS result",
    sql("sp_registrar_anclaje","$1, $2, $3, $4, $5::jsonb, $6, $7::text[]"),
    sql("sp_modificar_anclaje","$1, $2, $3, $4, $5, $6, $7, $8::jsonb, $9, $10::text[]"),
    sql("sp_eliminar_anclaje","$1, $2, $3, $4, $5, $6, $7")
  ]);
  expect(calls[6].values).toEqual(["Miranda","Chacao","Chacao","Hito",JSON.stringify({latitud:10,longitud:-66,altitud_respecto_suelo:2,azimut:0,inclinacion:0,rotacion:0,radio_activacion:15,escala_visualizacion:1}),7,["https://example.org"]]);
  expect(calls[7].values?.slice(4,7)).toEqual([10,-66,2]);
}

/** @brief HU-19/20/36/37: contratos de incidencias y número OUT. */
async function incidentContract(): Promise<void> {
  rows = [{ p_reporte: 23 }];
  expect(await incidents.reportIncident(visitor,{ detectedAt:"2026-12-04 10:00", estimatedDate:"2026-12-08", severity:"medio", narrative:"Demo", landmark:key, segments:[] })).toBe(23);
  rows = [];
  await incidents.listIncidents(officer);
  await incidents.verifyIncident(officer,23,true,"crítico");
  await incidents.extendIncident(officer,23,"2026-12-10","Justificación");
  await incidents.closeIncident(officer,23);
  expect(statements()).toEqual([
    sql("sp_reportar_incidencia","$1::timestamp, $2::date, $3, $4, $5::jsonb, $6::jsonb, NULL"),
    sql("fn_consultar_incidencias","","SELECT * FROM"),sql("sp_verificar_incidencia","$1, $2, $3"),
    sql("sp_prorrogar_incidencia","$1, $2::date, $3"),sql("sp_cerrar_incidencia","$1")
  ]);
  expect(calls[0].values).toEqual(["2026-12-04 10:00","2026-12-08","medio","Demo",JSON.stringify({nombre_estado:"Miranda",nombre_municipio:"Chacao",nombre_parroquia:"Chacao",nombre_hito:"Hito"}),"[]"]);
  expect(calls[4].role).toBe("rol_funcionario");
}

/** @brief HU-22, RP-1 y VA-4: salidas generadas y funciones JSON. */
async function evaluationReportContract(): Promise<void> {
  rows = [{p_codigo:"DEMO"}];
  expect(await evaluations.publishRouteReview(visitor,9,route,rating)).toBe("DEMO");
  expect(await evaluations.publishLandmarkReview(visitor,9,key,rating)).toBe("DEMO");
  rows = [{result:{disponibles:2}}];
  expect(await reports.conservationReport(entity,null,null)).toEqual({disponibles:2});
  rows = [{result:{nivel:"verde"}}];
  expect(await reports.routeSafety(visitor,route)).toEqual({nivel:"verde"});
  expect(statements()).toEqual([
    sql("sp_publicar_evaluacion_ruta","$1, $2, $3, $4, $5, $6, $7, NULL"),
    sql("sp_publicar_evaluacion_hito","$1, $2, $3, $4, $5, $6, $7, $8, NULL"),
    "SELECT rutasvzla.fn_reporte_conservacion($1, $2) AS result",
    "SELECT rutasvzla.fn_seguridad_ruta($1, $2, $3) AS result"
  ]);
  expect(calls[0].values).toEqual([9,"Miranda","Chacao","Ruta",5,4,"Demo"]);
  expect(calls[2].role).toBe("rol_ente");
}

/** @brief No silenciar errores SQL ni devolver salidas OUT inválidas. */
async function invalidOutput(): Promise<void> {
  rows = [{p_codigo:null}];
  await expect(evaluations.publishRouteReview(visitor,9,route,rating)).rejects.toThrow();
  failure = new Error("rechazo del gestor");
  await expect(heritage.createCategory(admin,"nombre'; SELECT 1; --")).rejects.toBe(failure);
  expect(calls[1].values).toEqual(["nombre'; SELECT 1; --"]);
}
function cases(): void {
  it("hitos y categorías",heritageContract);
  it("anclajes y recursos",spatialContract);
  it("incidencias",incidentContract);
  it("evaluaciones y reportes",evaluationReportContract);
  it("errores y parámetros enlazados",invalidOutput);
}
describe("repositorios de patrimonio y operaciones",cases);
