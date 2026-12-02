// La ruta se identifica por estado, municipio y nombre (clave del modelo); el enlace
// a su detalle (V04) lleva los tres, codificados.
import { describe, expect, it } from "vitest";
import { routeHref } from "./route-links";

function encodesEachKeyPart(): void {
  expect(routeHref({ state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional de Caracas" })).toBe(
    "/rutas/Distrito%20Capital/Libertador/Ruta%20Fundacional%20de%20Caracas",
  );
}

function escapesSlashesAndQuestionMarks(): void {
  expect(routeHref({ state: "Miranda", municipality: "Sucre", name: "Petare ¿1/2?" })).toBe("/rutas/Miranda/Sucre/Petare%20%C2%BF1%2F2%3F");
}

function describeRouteHref(): void {
  it("codifica estado, municipio y nombre", encodesEachKeyPart);
  it("no deja que una barra o un signo de pregunta del nombre corten la URL", escapesSlashesAndQuestionMarks);
}

describe("routeHref", describeRouteHref);
