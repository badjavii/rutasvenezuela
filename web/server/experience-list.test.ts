import { expect, it } from "vitest";
import { experienceListParams, experienceReturnHref } from "./experience-list";

function preservesListOnReturn() {
  const form = new FormData();
  form.set("listQuery", "q=Ruta+50%25&page=2&dir=asc&sort=precio_total&vigencia=vigente&editar=anterior");
  const url = new URL(experienceReturnHref(form), "https://example.test");
  expect(url.pathname).toBe("/mis-experiencias");
  expect(Object.fromEntries(url.searchParams)).toEqual({
    q: "Ruta 50%", page: "2", dir: "asc", sort: "precio_total", vigencia: "vigente",
  });
}
function ignoresInvalidFilters() {
  const params = experienceListParams({ sort: "otro", vigencia: "otro", page: "-3" });
  expect(params).toMatchObject({ sort: "fecha_activacion", direction: "desc", page: 1 });
  expect(params.filters).toBeUndefined();
}
it("regresa a los filtros de V11 y cierra el editor", preservesListOnReturn);
it("mantiene el orden habitual y descarta filtros desconocidos", ignoresInvalidFilters);
