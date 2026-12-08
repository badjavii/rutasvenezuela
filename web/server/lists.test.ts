import { describe, expect, it } from "vitest";
import { parseListParams } from "./lists";
import type { ListConfig } from "./lists";

const config: ListConfig = {
  sortable: ["nombre", "estado"],
  defaultSort: "nombre",
  pageSize: 20,
};

function defaults(): void {
  expect(parseListParams({}, config)).toEqual({
    query: "",
    sort: "nombre",
    direction: "asc",
    page: 1,
    limit: 20,
    offset: 0,
  });
}

function valid(): void {
  const params = parseListParams({ q: "  Av.   Urdaneta ", sort: "estado", dir: "desc", page: "3" }, config);
  expect(params).toEqual({
    query: "Av. Urdaneta",
    sort: "estado",
    direction: "desc",
    page: 3,
    limit: 20,
    offset: 40,
  });
}

function unknownColumn(): void {
  expect(parseListParams({ sort: "nombre; DROP TABLE via" }, config).sort).toBe("nombre");
  expect(parseListParams({ sort: "id_cuenta" }, config).sort).toBe("nombre");
}

function badPage(): void {
  expect(parseListParams({ page: "0" }, config).page).toBe(1);
  expect(parseListParams({ page: "-2" }, config).page).toBe(1);
  expect(parseListParams({ page: "2.5" }, config).page).toBe(1);
  expect(parseListParams({ page: "abc" }, config).page).toBe(1);
  expect(parseListParams({ page: "99999999999" }, config).page).toBe(1);
}

function repeated(): void {
  expect(parseListParams({ q: ["Catedral", "Plaza"], page: ["2", "5"] }, config)).toMatchObject({
    query: "Catedral",
    page: 2,
  });
}

function longQuery(): void {
  expect(parseListParams({ q: "a".repeat(150) }, config).query).toHaveLength(100);
}

function direction(): void {
  expect(parseListParams({ dir: "DESC" }, config).direction).toBe("asc");
  expect(parseListParams({ dir: "cualquiera" }, config).direction).toBe("asc");
}

function describeParse(): void {
  it("usa los valores por defecto cuando la URL no trae parámetros", defaults);
  it("acepta búsqueda, columna de la lista blanca, dirección y página", valid);
  it("ignora una columna que no está en la lista blanca", unknownColumn);
  it("vuelve a la página 1 si la página no es un entero positivo", badPage);
  it("toma el primer valor si un parámetro viene repetido", repeated);
  it("recorta la búsqueda a 100 caracteres", longQuery);
  it("solo acepta desc como dirección descendente", direction);
}

describe("parseListParams", describeParse);
