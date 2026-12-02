// Tiempos reales de una ruta (VA-1, criterio 2): el hito después del cual más
// recorridos se abandonan.
import { describe, expect, it } from "vitest";
import { peakAbandonment } from "./trip-stats";

function picksTheLargestCount(): void {
  expect(peakAbandonment([32, 49, 77, 0])).toBe(2);
}

function keepsTheFirstOnATie(): void {
  expect(peakAbandonment([5, 9, 9])).toBe(1);
}

function noAbandonmentsMeansNoPeak(): void {
  expect(peakAbandonment([])).toBeNull();
  expect(peakAbandonment([0, 0, 0])).toBeNull();
}

function describePeakAbandonment(): void {
  it("elige el hito con más abandonos", picksTheLargestCount);
  it("en un empate se queda con el primero de la secuencia", keepsTheFirstOnATie);
  it("sin abandonos no marca ningún hito", noAbandonmentsMeansNoPeak);
}

describe("peakAbandonment", describePeakAbandonment);
