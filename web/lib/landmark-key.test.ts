// El editor de rutas envía cada hito de la secuencia con su clave del modelo
// (estado, municipio, parroquia y nombre). La server action la lee con decodeLandmarkKey.
import { describe, expect, it } from "vitest";
import { decodeLandmarkKey, encodeLandmarkKey } from "./landmark-key";
import type { LandmarkKey } from "./landmark-key";

const catedral: LandmarkKey = { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Catedral de Caracas" };

function roundTrip(): void {
  expect(decodeLandmarkKey(encodeLandmarkKey(catedral))).toEqual(catedral);
}

function keepsSeparatorsInsideNames(): void {
  const odd: LandmarkKey = { state: "Miranda", municipality: "Sucre", parish: "Petare", name: 'Casa "Los | Arcos"' };
  expect(decodeLandmarkKey(encodeLandmarkKey(odd))).toEqual(odd);
}

function rejectsMalformedValues(): void {
  expect(decodeLandmarkKey("")).toBeNull();
  expect(decodeLandmarkKey("Catedral de Caracas")).toBeNull();
  expect(decodeLandmarkKey('["Distrito Capital","Libertador","Catedral"]')).toBeNull();
  expect(decodeLandmarkKey('["Distrito Capital","Libertador","Catedral",""]')).toBeNull();
  expect(decodeLandmarkKey('["Distrito Capital","Libertador","Catedral",7]')).toBeNull();
  expect(decodeLandmarkKey('{"state":"Distrito Capital"}')).toBeNull();
  expect(decodeLandmarkKey(JSON.stringify(["a", "b", "c", "x".repeat(101)]))).toBeNull();
}

function describeLandmarkKey(): void {
  it("ida y vuelta de la clave de un hito", roundTrip);
  it("conserva comillas y barras dentro de los nombres", keepsSeparatorsInsideNames);
  it("rechaza valores que no son cuatro textos de 1 a 100 caracteres", rejectsMalformedValues);
}

describe("encodeLandmarkKey y decodeLandmarkKey", describeLandmarkKey);
