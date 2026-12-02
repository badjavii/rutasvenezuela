// Filtros del reporte RP-3 (V21): rango de fechas de inicio del recorrido (criterio 3;
// por defecto, los últimos 90 días según la definición de V21) y estado y municipio,
// solo entre los de competencia de la institución (criterio 5).
import { describe, expect, it } from "vitest";
import { caracasDate, parseRouteFlowFilters } from "./route-flow-filters";

const COMPETENCE = [
  { state: "Distrito Capital", municipalities: ["Libertador"] },
  { state: "Miranda", municipalities: ["Brión", "Chacao", "Sucre"] },
];

function defaultsToLastNinetyDays(): void {
  expect(parseRouteFlowFilters({}, COMPETENCE, "2026-12-01")).toEqual({ from: "2026-09-02", to: "2026-12-01", error: "", state: "", municipality: "" });
}

function keepsTheChosenRange(): void {
  const filters = parseRouteFlowFilters({ desde: "2026-08-01", hasta: "2026-10-31" }, COMPETENCE, "2026-12-01");
  expect(filters.from).toBe("2026-08-01");
  expect(filters.to).toBe("2026-10-31");
  expect(parseRouteFlowFilters({ hasta: "2026-10-31" }, COMPETENCE, "2026-12-01")).toMatchObject({ from: "", to: "2026-10-31" });
}

function reportsAnInvertedRange(): void {
  expect(parseRouteFlowFilters({ desde: "2026-10-31", hasta: "2026-08-01" }, COMPETENCE, "2026-12-01").error).toBe("La fecha inicial es posterior a la final.");
}

function acceptsOnlyCompetenceTerritory(): void {
  expect(parseRouteFlowFilters({ estado: "Miranda", municipio: "Chacao" }, COMPETENCE, "2026-12-01")).toMatchObject({ state: "Miranda", municipality: "Chacao" });
  expect(parseRouteFlowFilters({ estado: "Miranda", municipio: "Baruta" }, COMPETENCE, "2026-12-01")).toMatchObject({ state: "Miranda", municipality: "" });
  expect(parseRouteFlowFilters({ estado: "Zulia", municipio: "Maracaibo" }, COMPETENCE, "2026-12-01")).toMatchObject({ state: "", municipality: "" });
  expect(parseRouteFlowFilters({ municipio: "Libertador" }, COMPETENCE, "2026-12-01")).toMatchObject({ state: "", municipality: "" });
}

function usesVenezuelanDate(): void {
  expect(caracasDate(new Date("2026-12-02T02:30:00Z"))).toBe("2026-12-01");
  expect(caracasDate(new Date("2026-12-02T04:30:00Z"))).toBe("2026-12-02");
}

function describeRouteFlowFilters(): void {
  it("el día de hoy es el de Venezuela, no el de UTC", usesVenezuelanDate);
  it("sin fechas usa los últimos 90 días", defaultsToLastNinetyDays);
  it("respeta el rango elegido", keepsTheChosenRange);
  it("avisa si el rango está invertido", reportsAnInvertedRange);
  it("solo acepta estado y municipio de competencia", acceptsOnlyCompetenceTerritory);
}

describe("parseRouteFlowFilters", describeRouteFlowFilters);
