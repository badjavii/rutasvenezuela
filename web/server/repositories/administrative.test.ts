/**
 * @file administrative.test.ts
 * @author Javier Otero
 * @brief Pruebas unitarias de los 21 contratos de repositorios administrativos.
 * @security La sesión se recibe de la aplicación; el gestor valida autorización de negocio.
 */
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import { withActor } from "../db/actor";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { listStates, createState, updateState, deleteState, listMunicipalities, createMunicipality, updateMunicipality, deleteMunicipality, listParishes, createParish, updateParish, deleteParish } from "./territory";
import { listEvents, createEvent, updateEvent, deleteEvent } from "./events";
import { listInstitutions, listCompetencies, createInstitution, updateInstitution, deleteInstitution } from "./institutions";

vi.mock("../db/actor");

const session: Session = { accountId: 42, role: "rol_administrador" };
const calls: { text: string; values: unknown[] | undefined }[] = [];
let rows: Record<string, unknown>[] = [];
let failure: Error | null = null;

async function query(text: string, values?: unknown[]): Promise<QueryResult> {
  calls.push({ text: text, values: values });
  if (failure !== null) {
    throw failure;
  }
  return { command: "", rowCount: rows.length, oid: 0, fields: [], rows: rows };
}

function release(): void {}
const client: DatabaseClient = { query: query, release: release };

async function execute<Result>(actor: Session, operation: ActorOperation<Result>): Promise<Result> {
  expect(actor).toEqual(session);
  return operation(client);
}

function reset(): void {
  calls.length = 0;
  rows = [];
  failure = null;
  vi.mocked(withActor).mockImplementation(execute);
}

beforeEach(reset);

async function territoryOperations(): Promise<void> {
  rows = [{ nombre_estado: "Miranda" }];
  expect(await listStates(session)).toEqual([{ name: "Miranda" }]);
  rows = [];
  await createState(session, "Miranda");
  await updateState(session, "A", "B");
  await deleteState(session, "B");
  await listMunicipalities(session, "Miranda");
  await createMunicipality(session, "Miranda", "Chacao");
  await updateMunicipality(session, "A", "B", "C", "D");
  await deleteMunicipality(session, "Miranda", "Chacao");
  await listParishes(session, "Miranda", "Chacao");
  await createParish(session, "Miranda", "Chacao", "Chacao");
  await updateParish(session, "A", "B", "C", "D", "E", "F");
  await deleteParish(session, "Miranda", "Chacao", "Chacao");
  expect(calls).toEqual([
    { text: "SELECT * FROM rutasvzla.fn_consultar_estados()", values: [] },
    { text: "CALL rutasvzla.sp_registrar_estado($1)", values: ["Miranda"] },
    { text: "CALL rutasvzla.sp_modificar_estado($1, $2)", values: ["A", "B"] },
    { text: "CALL rutasvzla.sp_eliminar_estado($1)", values: ["B"] },
    { text: "SELECT * FROM rutasvzla.fn_consultar_municipios($1)", values: ["Miranda"] },
    { text: "CALL rutasvzla.sp_registrar_municipio($1, $2)", values: ["Miranda", "Chacao"] },
    { text: "CALL rutasvzla.sp_modificar_municipio($1, $2, $3, $4)", values: ["A", "B", "C", "D"] },
    { text: "CALL rutasvzla.sp_eliminar_municipio($1, $2)", values: ["Miranda", "Chacao"] },
    { text: "SELECT * FROM rutasvzla.fn_consultar_parroquias($1, $2)", values: ["Miranda", "Chacao"] },
    { text: "CALL rutasvzla.sp_registrar_parroquia($1, $2, $3)", values: ["Miranda", "Chacao", "Chacao"] },
    { text: "CALL rutasvzla.sp_modificar_parroquia($1, $2, $3, $4, $5, $6)", values: ["A", "B", "C", "D", "E", "F"] },
    { text: "CALL rutasvzla.sp_eliminar_parroquia($1, $2, $3)", values: ["Miranda", "Chacao", "Chacao"] },
  ]);
}

async function eventOperations(): Promise<void> {
  const hito = { state: "Miranda", municipality: "Chacao", parish: "Chacao", name: "Galería" };
  rows = [{ nombre_estado: "Miranda", nombre_municipio: "Chacao", nombre_parroquia: "Chacao", nombre_hito: "Galería", nombre_evento: "Fiesta", fecha_inicio: "2026-12-08" }];
  expect(await listEvents(session, hito)).toEqual([{ ...hito, eventName: "Fiesta", startDate: "2026-12-08" }]);
  await createEvent(session, hito, "Fiesta", "2026-12-08");
  await updateEvent(session, hito, "Fiesta", "2026-12-08", "Nueva", "2026-12-09");
  await deleteEvent(session, hito, "Fiesta", "2026-12-08");
  expect(calls[1]).toEqual({ text: "CALL rutasvzla.sp_registrar_evento($1, $2, $3, $4, $5, $6::date)", values: ["Miranda", "Chacao", "Chacao", "Galería", "Fiesta", "2026-12-08"] });
  expect(calls[2].values).toEqual(["Miranda", "Chacao", "Chacao", "Galería", "Fiesta", "2026-12-08", "Nueva", "2026-12-09"]);
  expect(calls[3].text).toContain("sp_eliminar_evento");
}

async function institutionOperations(): Promise<void> {
  const draft = { rif: "TEST-RIF", name: "Ente", level: "municipal", liaison: "Contacto", decree: "D-1", municipalities: [{ state: "Miranda", municipality: "Chacao" }] };
  await listInstitutions(session);
  await listCompetencies(session, draft.rif);
  await createInstitution(session, draft, "clave-ficticia");
  await updateInstitution(session, "OLD", draft, null);
  await deleteInstitution(session, draft.rif);
  expect(calls[2]).toEqual({ text: "CALL rutasvzla.sp_registrar_ente($1, $2, $3, $4, $5, $6, $7::jsonb)", values: ["TEST-RIF", "Ente", "municipal", "Contacto", "D-1", "clave-ficticia", JSON.stringify([{ nombre_estado: "Miranda", nombre_municipio: "Chacao" }])] });
  expect(calls[3].values).toEqual(["OLD", "TEST-RIF", "Ente", "municipal", "Contacto", "D-1", null, JSON.stringify([{ nombre_estado: "Miranda", nombre_municipio: "Chacao" }])]);
}

async function propagatesDatabaseError(): Promise<void> {
  failure = new Error("rechazo del gestor");
  await expect(createState(session, "Miranda")).rejects.toBe(failure);
}

async function parameterizesUntrustedInput(): Promise<void> {
  const value = "nombre'; SELECT 1; --";
  await createState(session, value);
  expect(calls[0]).toEqual({ text: "CALL rutasvzla.sp_registrar_estado($1)", values: [value] });
}

function cases(): void {
  it("invoca las doce rutinas de territorio con parámetros", territoryOperations);
  it("invoca las cuatro rutinas de eventos", eventOperations);
  it("invoca las cinco rutinas de instituciones", institutionOperations);
  it("propaga el rechazo del gestor", propagatesDatabaseError);
  it("no concatena entradas en SQL", parameterizesUntrustedInput);
}

describe("administrative repositories", cases);
