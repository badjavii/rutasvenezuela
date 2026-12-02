import { describe, expect, it } from "vitest";
import { listHref, pageCount, sortHref } from "./list-links";
import type { ListParams } from "@/server/lists";

const params: ListParams = {
  query: "Av. Urdaneta",
  sort: "nombre",
  direction: "asc",
  page: 2,
  limit: 20,
  offset: 20,
};

function keeps(): void {
  expect(listHref("/admin/vias", params, {})).toBe("/admin/vias?q=Av.+Urdaneta&sort=nombre&dir=asc&page=2");
}

function changes(): void {
  expect(listHref("/admin/vias", params, { page: 3 })).toBe("/admin/vias?q=Av.+Urdaneta&sort=nombre&dir=asc&page=3");
}

function omits(): void {
  expect(listHref("/admin/vias", params, { query: "", page: 1 })).toBe("/admin/vias?sort=nombre&dir=asc");
}

function describeListHref(): void {
  it("conserva búsqueda, orden y página", keeps);
  it("cambia solo lo que se pide", changes);
  it("omite la búsqueda vacía y la página 1", omits);
}

describe("listHref", describeListHref);

function newColumn(): void {
  expect(sortHref("/admin/vias", params, "estado")).toBe("/admin/vias?q=Av.+Urdaneta&sort=estado&dir=asc");
}

function sameColumn(): void {
  expect(sortHref("/admin/vias", params, "nombre")).toBe("/admin/vias?q=Av.+Urdaneta&sort=nombre&dir=desc");
  const descending: ListParams = { ...params, direction: "desc" };
  expect(sortHref("/admin/vias", descending, "nombre")).toBe("/admin/vias?q=Av.+Urdaneta&sort=nombre&dir=asc");
}

function describeSortHref(): void {
  it("ordena ascendente por una columna nueva y vuelve a la página 1", newColumn);
  it("invierte la dirección si se pulsa la columna actual", sameColumn);
}

describe("sortHref", describeSortHref);

function pages(): void {
  expect(pageCount(412, 20)).toBe(21);
  expect(pageCount(40, 20)).toBe(2);
  expect(pageCount(0, 20)).toBe(1);
}

function describePageCount(): void {
  it("calcula las páginas y deja al menos una", pages);
}

describe("pageCount", describePageCount);
