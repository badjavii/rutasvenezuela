/**
 * @file guides.test.ts
 * @author Sebastián Armas
 * @brief Contrato unitario de V18 · Guías (HU-29).
 */
import { beforeEach, expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import { encodeKeyParts } from "@/lib/key-parts";
import { deleteGuide, loadGuide, loadGuides, saveGuide } from "./guides";
import type { GuideInput } from "./guides";
vi.mock("../db/actor");

const session: Session = { accountId: 1, role: "rol_administrador" };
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

const KEY = { rtn: "0187-2214", license: "LIC-DC-5530" };
const SUCRE = { value: encodeKeyParts(["Miranda", "Sucre"]), label: "Sucre", detail: "Miranda" };

async function guides(): Promise<void> {
  answers = [[{
    rtn: "0187-2214", codigo_licencia: "LIC-DC-5530", acreditacion: "INATUR", anios_trayectoria: 8, tarifa_horaria: "320.00",
    idiomas: ["español", "inglés"], especialidades: ["historia"], zonas: 2, rutas: 1,
    municipios: [{ estado: "Distrito Capital", municipio: "Libertador" }, { estado: "Miranda", municipio: "Sucre" }],
    experiencias: 0, contrataciones: 3, validaciones: 4,
  }]];
  expect(await loadGuides(session)).toEqual([{
    key: KEY, accreditation: "INATUR", years: 8, specialties: ["historia"], languages: ["español", "inglés"], hourlyRate: 320,
    zone: ["Libertador", "Sucre"], activity: { routes: 1, experiences: 0, hires: 3, validations: 4 },
  }]);
  expect(calls).toEqual([{ statement: "SELECT * FROM rutasvzla.fn_consultar_guias()", values: [] }]);
}
it("lista los guías con su zona y su actividad", guides);

async function detail(): Promise<void> {
  answers = [[{
    acreditacion: "INATUR", anios_trayectoria: 8, tarifa_horaria: "320.50", idiomas: ["español"], especialidades: ["historia"],
    zonas: [{ estado: "Miranda", municipio: "Sucre" }], rutas: [],
  }]];
  expect(await loadGuide(session, KEY)).toEqual({
    key: KEY, accreditation: "INATUR", years: 8, specialties: ["historia"], languages: ["español"], hourlyRate: "320,50", zone: [SUCRE],
  });
  expect(calls).toEqual([{ statement: "SELECT * FROM rutasvzla.fn_consultar_guia($1, $2)", values: ["0187-2214", "LIC-DC-5530"] }]);
  answers = [Object.assign(new Error("no existe"), { code: "P0002" })];
  expect(await loadGuide(session, KEY)).toBeNull();
}
it("lee el guía para editarlo, o null si no existe", detail);

const INPUT: GuideInput = {
  key: { rtn: "0200-1111", license: "LIC-MI-0001" }, accreditation: "Baquiano", years: 3, hourlyRate: 150.5,
  specialties: ["montaña"], languages: ["español"], zone: [{ state: "Miranda", municipality: "Sucre" }], password: "clave-nueva",
};

const ZONES = JSON.stringify([{ estado: "Miranda", municipio: "Sucre" }]);

async function registered(): Promise<void> {
  await saveGuide(session, null, INPUT);
  expect(calls).toEqual([{
    statement: "CALL rutasvzla.sp_registrar_guia($1, $2, $3, $4, $5, $6, $7, $8, $9)",
    values: ["0200-1111", "LIC-MI-0001", "Baquiano", 3, 150.5, "clave-nueva", ["español"], ["montaña"], ZONES],
  }]);
}
it("registra el guía con su cuenta, sus listas y su zona", registered);

async function modified(): Promise<void> {
  await saveGuide(session, KEY, { ...INPUT, password: null });
  expect(calls).toEqual([{
    statement: "CALL rutasvzla.sp_modificar_guia($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)",
    values: ["0187-2214", "LIC-DC-5530", "0200-1111", "LIC-MI-0001", "Baquiano", 3, 150.5, null, ["español"], ["montaña"], ZONES],
  }]);
  await deleteGuide(session, KEY);
  expect(calls[1]).toEqual({ statement: "CALL rutasvzla.sp_eliminar_guia($1, $2)", values: ["0187-2214", "LIC-DC-5530"] });
}
it("modifica el guía con su clave anterior, sin contraseña la conserva, y lo elimina", modified);
