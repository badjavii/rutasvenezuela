// Clave de un guía (pk_guia): RTN y código de licencia. Adscribir guías a una ruta
// fija (HU-28) envía una por guía.
import { describe, expect, it } from "vitest";
import { decodeGuideKey, encodeGuideKey } from "./guide-key";

function roundTrip(): void {
  const key = { rtn: "0187-2214", license: "LIC-DC-5530" };
  expect(decodeGuideKey(encodeGuideKey(key))).toEqual(key);
}

function rejectsMalformedKeys(): void {
  expect(decodeGuideKey('["0187-2214"]')).toBeNull();
  expect(decodeGuideKey('["0187-2214",""]')).toBeNull();
  expect(decodeGuideKey(JSON.stringify(["0187-2214", "L".repeat(31)]))).toBeNull();
  expect(decodeGuideKey("0187-2214")).toBeNull();
}

function describeGuideKey(): void {
  it("ida y vuelta de RTN y licencia", roundTrip);
  it("rechaza claves incompletas o de más de 30 caracteres", rejectsMalformedKeys);
}

describe("encodeGuideKey y decodeGuideKey", describeGuideKey);
