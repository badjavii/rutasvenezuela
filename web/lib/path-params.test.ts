/**
 * @file path-params.test.ts
 * @author Sebastián Armas
 * @brief Contrato de la decodificación de los segmentos dinámicos de la URL.
 */
import { expect, it } from "vitest";
import { decodePathSegments } from "./path-params";

function decodesAccentsAndSpaces(): void {
  expect(decodePathSegments(["Distrito%20Capital", "Falc%C3%B3n", "Bri%C3%B3n"])).toEqual(["Distrito Capital", "Falcón", "Brión"]);
  expect(decodePathSegments(["Miranda", "Sucre"])).toEqual(["Miranda", "Sucre"]);
}
it("decodifica acentos y espacios de cada segmento", decodesAccentsAndSpaces);

function rejectsMalformed(): void {
  expect(decodePathSegments(["Miranda", "%E0%A4%A"])).toBeNull();
}
it("rechaza un segmento mal codificado", rejectsMalformed);

function rejectsEmptyOrLong(): void {
  expect(decodePathSegments(["Miranda", ""])).toBeNull();
  expect(decodePathSegments(["a".repeat(101)])).toBeNull();
  expect(decodePathSegments(["%C3%A1".repeat(100)])).toEqual(["á".repeat(100)]);
}
it("rechaza segmentos vacíos o de más de 100 caracteres ya decodificados", rejectsEmptyOrLong);
