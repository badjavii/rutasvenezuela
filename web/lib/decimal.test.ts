// Números de los formularios en formato venezolano: coma decimal y punto de miles
// opcional (tarifa básica, coordenadas, elevación).
import { describe, expect, it } from "vitest";
import { parseDecimal } from "./decimal";

function readsCommaDecimals(): void {
  expect(parseDecimal("3,50")).toBe(3.5);
  expect(parseDecimal("1.572,50")).toBe(1572.5);
  expect(parseDecimal("-66,912305")).toBe(-66.912305);
  expect(parseDecimal(" 902 ")).toBe(902);
}

function acceptsAPointWhenThereIsNoComma(): void {
  expect(parseDecimal("10.501842")).toBe(10.501842);
}

function rejectsWhatIsNotANumber(): void {
  expect(parseDecimal("")).toBeNull();
  expect(parseDecimal("3,5,0")).toBeNull();
  expect(parseDecimal("abc")).toBeNull();
  expect(parseDecimal("1e3")).toBeNull();
  expect(parseDecimal("Bs. 3,50")).toBeNull();
}

function describeParseDecimal(): void {
  it("lee coma decimal y punto de miles", readsCommaDecimals);
  it("acepta punto decimal si no hay coma", acceptsAPointWhenThereIsNoComma);
  it("rechaza lo que no es un número", rejectsWhatIsNotANumber);
}

describe("parseDecimal", describeParseDecimal);
