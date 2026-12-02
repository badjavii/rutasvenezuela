// Listas de texto libre de un formulario (idiomas y especialidades del guía, HU-29.1):
// cada valor es una fila de guia_idioma o guia_especialidad, VARCHAR(100), y la clave
// primaria no admite repetidos.
import { describe, expect, it } from "vitest";
import { addListItem } from "./text-list";

function addsATrimmedValue(): void {
  expect(addListItem(["Español"], "  Inglés  ", 100)).toEqual({ list: ["Español", "Inglés"], error: "" });
  expect(addListItem([], "Historia   colonial", 100)).toEqual({ list: ["Historia colonial"], error: "" });
}

function ignoresAnEmptyValue(): void {
  expect(addListItem(["Español"], "   ", 100)).toEqual({ list: ["Español"], error: "" });
}

function rejectsARepeatedValue(): void {
  expect(addListItem(["Español", "Inglés"], "inglés", 100)).toEqual({ list: ["Español", "Inglés"], error: "«inglés» ya está en la lista." });
}

function rejectsATooLongValue(): void {
  expect(addListItem([], "abcdef", 5)).toEqual({ list: [], error: "Escribe como máximo 5 caracteres." });
}

function describeAddListItem(): void {
  it("agrega el valor sin espacios de más", addsATrimmedValue);
  it("ignora un valor vacío", ignoresAnEmptyValue);
  it("no repite un valor, sin distinguir mayúsculas", rejectsARepeatedValue);
  it("rechaza un valor más largo que la columna", rejectsATooLongValue);
}

describe("addListItem", describeAddListItem);
