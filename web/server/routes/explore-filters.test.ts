// Filtros de V02 (HU-03, criterio 1): categoría y municipio o estado. Los valores
// salen de la URL y se aceptan solo si están en el catálogo que devolvió el gestor.
import { describe, expect, it } from "vitest";
import { parseExploreFilters } from "./explore-filters";
import type { ExploreCatalog } from "./explore-filters";

const catalog: ExploreCatalog = {
  categories: ["Histórico", "Religioso"],
  territories: [
    { state: "Distrito Capital", municipalities: ["Libertador"] },
    { state: "Miranda", municipalities: ["Chacao", "El Hatillo"] },
  ],
};

function emptyUrlIsNotReady(): void {
  expect(parseExploreFilters({}, catalog)).toEqual({
    category: "",
    scope: "municipio",
    state: "",
    municipality: "",
    order: "calificacion",
    ready: false,
  });
}

function acceptsAMunicipalitySearch(): void {
  const raw = { categoria: "Histórico", ambito: "municipio", estado: "Miranda", municipio: "Chacao", orden: "duracion" };
  expect(parseExploreFilters(raw, catalog)).toEqual({
    category: "Histórico",
    scope: "municipio",
    state: "Miranda",
    municipality: "Chacao",
    order: "duracion",
    ready: true,
  });
}

function acceptsAStateSearchWithoutMunicipality(): void {
  const filters = parseExploreFilters({ categoria: "Religioso", ambito: "estado", estado: "Miranda", municipio: "Chacao" }, catalog);
  expect(filters.scope).toBe("estado");
  expect(filters.municipality).toBe("");
  expect(filters.ready).toBe(true);
}

function rejectsValuesOutsideTheCatalog(): void {
  expect(parseExploreFilters({ categoria: "Inventada", ambito: "estado", estado: "Miranda" }, catalog).category).toBe("");
  expect(parseExploreFilters({ categoria: "Histórico", ambito: "estado", estado: "Zulia" }, catalog).state).toBe("");
  expect(parseExploreFilters({ categoria: "Histórico", estado: "Miranda", municipio: "Libertador" }, catalog).municipality).toBe("");
  expect(parseExploreFilters({ orden: "precio" }, catalog).order).toBe("calificacion");
}

function municipalityScopeNeedsAMunicipality(): void {
  expect(parseExploreFilters({ categoria: "Histórico", ambito: "municipio", estado: "Miranda" }, catalog).ready).toBe(false);
  expect(parseExploreFilters({ ambito: "estado", estado: "Miranda" }, catalog).ready).toBe(false);
}

function takesTheFirstRepeatedValue(): void {
  expect(parseExploreFilters({ categoria: ["Religioso", "Histórico"] }, catalog).category).toBe("Religioso");
}

function describeParseExploreFilters(): void {
  it("sin parámetros no busca y ordena por calificación", emptyUrlIsNotReady);
  it("acepta categoría, municipio de su estado y orden", acceptsAMunicipalitySearch);
  it("busca por estado sin municipio", acceptsAStateSearchWithoutMunicipality);
  it("descarta categorías, estados, municipios y órdenes fuera del catálogo", rejectsValuesOutsideTheCatalog);
  it("buscar por municipio exige elegir uno; toda búsqueda exige categoría", municipalityScopeNeedsAMunicipality);
  it("toma el primer valor de un parámetro repetido", takesTheFirstRepeatedValue);
}

describe("parseExploreFilters", describeParseExploreFilters);
