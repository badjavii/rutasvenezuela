/**
 * @file heritage-preview.test.ts
 * @author Javier Otero
 * @brief Casos unitarios de los estados de muestra V14, V15, V09 y V12.
 * @note Las comprobaciones representan respuestas de ejemplo; PostgreSQL
 * es la autoridad para las operaciones reales.
 */
import { describe, expect, it } from "vitest";
import { catalogConflict, incidentTargetError, incidentActionError, extensionError } from "./heritage-preview";

function catalogCases(): void {
  it("distingue claves originales y duplicadas", duplicates);
  it("impide un objetivo de incidencia ambiguo", target);
  it("representa las acciones permitidas según estado y competencia", incidentActions);
  it("representa el rechazo de una prórroga inválida", extensions);
}
function duplicates(): void {
  expect(catalogConflict(["A","B"],"A","")).toBe(true);
  expect(catalogConflict(["A","B"],"A","A")).toBe(false);
  expect(catalogConflict(["A","B"],"C","")).toBe(false);
}
function target(): void {
  expect(incidentTargetError("Hito",["Tramo"])).not.toBe("");
  expect(incidentTargetError("",[])).not.toBe("");
  expect(incidentTargetError("Hito",[])).toBe("");
  expect(incidentTargetError("",["Tramo"])).toBe("");
}
function incidentActions(): void {
  expect(incidentActionError("preliminar","verificar",true)).toBe("");
  expect(incidentActionError("preliminar","cerrar",true)).not.toBe("");
  expect(incidentActionError("activa","cerrar",false)).not.toBe("");
  expect(incidentActionError("vencida","prorrogar",true)).toBe("");
  expect(incidentActionError("vencida","cerrar",true)).not.toBe("");
}
function extensions(): void {
  expect(extensionError("2026-12-08","2026-12-08","Motivo")).not.toBe("");
  expect(extensionError("2026-12-08","2026-12-09"," ")).not.toBe("");
  expect(extensionError("2026-12-08","2026-12-09","Motivo")).toBe("");
}
describe("estados de las muestras patrimoniales",catalogCases);
