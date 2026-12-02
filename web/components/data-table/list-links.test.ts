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

describe("listHref", function describeListHref() {
  it("conserva búsqueda, orden y página", function keeps() {
    expect(listHref("/admin/vias", params, {})).toBe("/admin/vias?q=Av.+Urdaneta&sort=nombre&dir=asc&page=2");
  });

  it("cambia solo lo que se pide", function changes() {
    expect(listHref("/admin/vias", params, { page: 3 })).toBe("/admin/vias?q=Av.+Urdaneta&sort=nombre&dir=asc&page=3");
  });

  it("omite la búsqueda vacía y la página 1", function omits() {
    expect(listHref("/admin/vias", params, { query: "", page: 1 })).toBe("/admin/vias?sort=nombre&dir=asc");
  });
});

describe("sortHref", function describeSortHref() {
  it("ordena ascendente por una columna nueva y vuelve a la página 1", function newColumn() {
    expect(sortHref("/admin/vias", params, "estado")).toBe("/admin/vias?q=Av.+Urdaneta&sort=estado&dir=asc");
  });

  it("invierte la dirección si se pulsa la columna actual", function sameColumn() {
    expect(sortHref("/admin/vias", params, "nombre")).toBe("/admin/vias?q=Av.+Urdaneta&sort=nombre&dir=desc");
    const descending: ListParams = { ...params, direction: "desc" };
    expect(sortHref("/admin/vias", descending, "nombre")).toBe("/admin/vias?q=Av.+Urdaneta&sort=nombre&dir=asc");
  });
});

describe("pageCount", function describePageCount() {
  it("calcula las páginas y deja al menos una", function pages() {
    expect(pageCount(412, 20)).toBe(21);
    expect(pageCount(40, 20)).toBe(2);
    expect(pageCount(0, 20)).toBe(1);
  });
});
