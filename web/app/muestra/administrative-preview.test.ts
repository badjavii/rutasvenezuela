import { describe, expect, it } from "vitest";
import { territoryRows, territoryKey, findTerritory, territoryConflict } from "./territory-preview";
import type { TerritoryRecord } from "./territory-preview";
import { institutionConflict, competencyError } from "./institution-preview";
import type { InstitutionPreview } from "./institution-preview";

const records: TerritoryRecord[] = [
  { parts: ["Miranda"], blocked: "Tiene municipios." },
  { parts: ["Mérida"], blocked: "Tiene municipios." },
  { parts: ["Miranda", "Libertador"], blocked: "" },
  { parts: ["Mérida", "Libertador"], blocked: "" },
  { parts: ["Miranda", "Libertador", "San José"], blocked: "" },
];

function territoryCases(): void {
  it("lista únicamente los hijos de la selección", childrenOnly);
  it("conserva las claves compuestas sin mezclar nombres", compositeKeys);
  it("detecta duplicados en el mismo padre y permite editar sin cambiar clave", duplicates);
}

function childrenOnly(): void {
  expect(territoryRows(records, ["Miranda"])).toEqual([records[2]]);
  expect(territoryRows(records, [])).toEqual(records.slice(0, 2));
}
function compositeKeys(): void {
  expect(findTerritory(records, territoryKey(["Mérida", "Libertador"]), 2)).toEqual(records[3]);
  expect(findTerritory(records, '["Miranda"]', 2)).toBeNull();
}
function duplicates(): void {
  expect(territoryConflict(records, ["Miranda", "Libertador"], null)).toBe(true);
  expect(territoryConflict(records, ["Miranda", "Libertador"], ["Miranda", "Libertador"])).toBe(false);
  expect(territoryConflict(records, ["Zulia", "Libertador"], null)).toBe(false);
}
const institutions: InstitutionPreview[] = [
  { rif: "DEMO-01", name: "Ente A", level: "municipal", liaison: "Enlace", decree: "Demo", municipalities: [["Miranda", "Chacao"]], blocked: "" },
];
function institutionCases(): void {
  it("distingue RIF y denominación duplicados", uniqueInstitution);
  it("representa errores de competencia territorial", territorialCompetency);
}
function uniqueInstitution(): void {
  expect(institutionConflict(institutions, "DEMO-01", "Otro", "")).toBe("rif");
  expect(institutionConflict(institutions, "DEMO-02", "Ente A", "")).toBe("denominacion");
  expect(institutionConflict(institutions, "DEMO-01", "Ente A", "DEMO-01")).toBe("");
}
function territorialCompetency(): void {
  expect(competencyError("municipal", [["Miranda","Chacao"],["Miranda","Baruta"]])).not.toBe("");
  expect(competencyError("estadal", [["Miranda","Chacao"],["Lara","Iribarren"]])).not.toBe("");
  expect(competencyError("estadal", [["Miranda","Chacao"],["Miranda","Baruta"]])).toBe("");
  expect(competencyError("nacional", [])).not.toBe("");
}
describe("V13 muestra", territoryCases);
describe("V18 instituciones muestra", institutionCases);
