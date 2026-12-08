"use server";
import { decodeKeyParts } from "@/lib/key-parts";
import { submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";
import { findTerritory, territoryConflict } from "../territory-preview";
import { TERRITORY_SAMPLE } from "./sample";

function text(data: FormData, field: string): string {
  const value = data.get(field);
  if (typeof value === "string") {
    return value.trim();
  }
  return "";
}
function error(message: string): FormState {
  return { status: "error", message: message, fieldErrors: {} };
}

export async function saveSampleTerritory(previous: FormState, data: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return error("No disponible.");
  }
  const depth = Number(text(data, "depth"));
  if (![1, 2, 3].includes(depth)) {
    return error("Nivel territorial inválido.");
  }
  const name = text(data, "nombre");
  let parent: string[] = [];
  if (depth > 1) {
    const found = findTerritory(TERRITORY_SAMPLE, text(data, "parent"), depth - 1);
    if (found === null) {
      return error("Elige una división territorial existente.");
    }
    parent = found.parts;
  }
  const oldKey = text(data, "previous");
  let old: string[] | null = null;
  if (oldKey !== "") {
    old = decodeKeyParts(oldKey, Array<number>(depth).fill(100));
    if (old === null || findTerritory(TERRITORY_SAMPLE, oldKey, depth) === null) {
      return error("Registro no reconocido.");
    }
  }
  let message = "";
  if (name === "" || name.length > 100) {
    message = "Escribe un nombre de hasta 100 caracteres.";
  } else if (territoryConflict(TERRITORY_SAMPLE, [...parent, name], old)) {
    message = "Ya existe ese nombre dentro de la misma división territorial.";
  }
  if (message !== "") {
    return { status: "error", message: "Revisa el nombre.", fieldErrors: { nombre: message }, values: submittedValues(data, ["nombre", "parent"]) };
  }
  return { status: "ok", message: "Muestra: operación válida; no se guardó ningún registro.", fieldErrors: {}, values: previous.values };
}

export async function deleteSampleTerritory(_previous: FormState, data: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") {
    return error("No disponible.");
  }
  const row = findTerritory(TERRITORY_SAMPLE, text(data, "key"), Number(text(data, "depth")));
  if (row === null) {
    return error("Registro no reconocido.");
  }
  if (row.blocked !== "") {
    return error(row.blocked);
  }
  return { status: "ok", message: "Muestra: no se eliminó ningún registro.", fieldErrors: {} };
}
