// Secuencia de una ruta fija (HU-17.1, criterio 1): hitos (conforma) y paradas (usa)
// con una sola numeración. Cada elemento viaja con su tipo y su clave del modelo.
import { describe, expect, it } from "vitest";
import { decodeRouteElement, encodeRouteElement } from "./route-element";
import type { RouteElement } from "./route-element";

const hito: RouteElement = {
  kind: "hito",
  landmark: { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Plaza Bolívar" },
};
const parada: RouteElement = { kind: "parada", terminalCode: "MET-L1-CAP" };

function roundTrip(): void {
  expect(decodeRouteElement(encodeRouteElement(hito))).toEqual(hito);
  expect(decodeRouteElement(encodeRouteElement(parada))).toEqual(parada);
}

function rejectsUnknownKindsAndBadKeys(): void {
  expect(decodeRouteElement('["comercio","x"]')).toBeNull();
  expect(decodeRouteElement('["parada",""]')).toBeNull();
  expect(decodeRouteElement(JSON.stringify(["parada", "x".repeat(31)]))).toBeNull();
  expect(decodeRouteElement('["hito","Distrito Capital","Libertador","Catedral"]')).toBeNull();
  expect(decodeRouteElement("parada")).toBeNull();
}

function describeRouteElement(): void {
  it("ida y vuelta de un hito y de una parada", roundTrip);
  it("rechaza otros tipos y claves incompletas o demasiado largas", rejectsUnknownKindsAndBadKeys);
}

describe("encodeRouteElement y decodeRouteElement", describeRouteElement);
