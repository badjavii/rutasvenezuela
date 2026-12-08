// Rango de fechas de inicio de los recorridos (VA-1, criterio 4). Vacío no filtra.
import { describe, expect, it } from "vitest";
import { parseDateRange } from "./date-range";

function emptyMeansNoLimit(): void {
  expect(parseDateRange({})).toEqual({ from: "", to: "", error: "" });
}

function readsBothDates(): void {
  expect(parseDateRange({ desde: "2026-08-01", hasta: "2026-10-31" })).toEqual({ from: "2026-08-01", to: "2026-10-31", error: "" });
  expect(parseDateRange({ desde: "2026-08-01" })).toEqual({ from: "2026-08-01", to: "", error: "" });
}

function dropsDatesThatDoNotExist(): void {
  expect(parseDateRange({ desde: "2026-02-30", hasta: "31/10/2026" })).toEqual({ from: "", to: "", error: "" });
}

function rejectsAnInvertedRange(): void {
  expect(parseDateRange({ desde: "2026-10-31", hasta: "2026-08-01" })).toEqual({
    from: "2026-10-31",
    to: "2026-08-01",
    error: "La fecha inicial es posterior a la final.",
  });
}

function describeParseDateRange(): void {
  it("sin fechas no limita el periodo", emptyMeansNoLimit);
  it("lee las fechas AAAA-MM-DD", readsBothDates);
  it("descarta fechas que no existen o con otro formato", dropsDatesThatDoNotExist);
  it("avisa si la fecha inicial es posterior a la final", rejectsAnInvertedRange);
}

describe("parseDateRange", describeParseDateRange);
