// Filtros de la pestaña Servicios de V04 (HU-04, criterios 1, 3 y 5): tipología,
// punto de partida y modo de transporte, leídos de la URL con valores por defecto.
import { describe, expect, it } from "vitest";
import { parseServiceFilters } from "./service-filters";

function defaults(): void {
  expect(parseServiceFilters({})).toEqual({
    typology: "gastronómico",
    origin: "inicio",
    mode: "a pie",
    position: null,
    needsPosition: false,
  });
}

function readsKnownValues(): void {
  const raw = { tipologia: "sanitario", desde: "inicio", modo: "bicicleta" };
  expect(parseServiceFilters(raw)).toMatchObject({ typology: "sanitario", origin: "inicio", mode: "bicicleta" });
}

function ignoresUnknownValues(): void {
  const raw = { tipologia: "farmacia", desde: "luna", modo: "avión" };
  expect(parseServiceFilters(raw)).toMatchObject({ typology: "gastronómico", origin: "inicio", mode: "a pie" });
}

function currentPositionNeedsCoordinates(): void {
  expect(parseServiceFilters({ desde: "posicion" })).toMatchObject({ origin: "posicion", position: null, needsPosition: true });
  const raw = { desde: "posicion", lat: "10.5061", lon: "-66.9146" };
  expect(parseServiceFilters(raw)).toMatchObject({
    origin: "posicion",
    position: { latitude: 10.5061, longitude: -66.9146 },
    needsPosition: false,
  });
}

function rejectsImpossibleCoordinates(): void {
  expect(parseServiceFilters({ desde: "posicion", lat: "95", lon: "-66.9" })).toMatchObject({ position: null, needsPosition: true });
  expect(parseServiceFilters({ desde: "posicion", lat: "10.5", lon: "-181" })).toMatchObject({ position: null, needsPosition: true });
  expect(parseServiceFilters({ desde: "posicion", lat: "1e1", lon: "2" })).toMatchObject({ position: null, needsPosition: true });
}

function positionOnlyCountsFromCurrentPosition(): void {
  const raw = { desde: "inicio", lat: "10.5", lon: "-66.9" };
  expect(parseServiceFilters(raw)).toMatchObject({ origin: "inicio", position: null, needsPosition: false });
}

function describeParseServiceFilters(): void {
  it("usa gastronómico, inicio de la ruta y a pie por defecto", defaults);
  it("lee la tipología, el punto de partida y el modo", readsKnownValues);
  it("descarta valores que no están en el catálogo", ignoresUnknownValues);
  it("desde la posición actual pide latitud y longitud", currentPositionNeedsCoordinates);
  it("rechaza coordenadas fuera de rango o mal escritas", rejectsImpossibleCoordinates);
  it("ignora las coordenadas si se calcula desde el inicio", positionOnlyCountsFromCurrentPosition);
}

describe("parseServiceFilters", describeParseServiceFilters);
