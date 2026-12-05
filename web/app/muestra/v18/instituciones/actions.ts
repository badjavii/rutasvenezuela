"use server";
import type { FormState } from "@/lib/form-state";
import { submittedValues, submittedLists } from "@/lib/form-state";
import { decodeKeyParts } from "@/lib/key-parts";
import { institutionConflict, competencyError } from "../../institution-preview";
import { INSTITUTIONS, municipalityOptions } from "./sample";

function text(data: FormData, field: string): string {
  const value = data.get(field);
  if (typeof value === "string") return value.trim();
  return "";
}
function failure(message: string): FormState {
  return { status: "error", message: message, fieldErrors: {} };
}
function knownOption(value: string, options: { value: string }[]): boolean {
  for (const option of options) {
    if (option.value === value) return true;
  }
  return false;
}
export async function saveSampleInstitution(_previous: FormState, data: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") return failure("No disponible.");
  const fields: Record<string, string> = {};
  const rif = text(data, "rif");
  const name = text(data, "denominacion");
  const previous = text(data, "previous");
  const level = text(data, "nivel");
  const duplicate = institutionConflict(INSTITUTIONS, rif, name, previous);
  if (duplicate !== "") fields[duplicate] = "Ya existe una institución con ese dato.";
  if (rif === "" || rif.length > 30) fields.rif = "Escribe un RIF de hasta 30 caracteres.";
  for (const field of ["denominacion", "enlace", "decreto"]) {
    const value = text(data, field);
    if (value === "" || value.length > 100) fields[field] = "Escribe un valor de hasta 100 caracteres.";
  }
  if (!["municipal", "estadal", "nacional"].includes(level)) fields.nivel = "Selecciona un nivel territorial.";
  if (previous === "" && text(data, "contrasena") === "") fields.contrasena = "Escribe una contraseña ficticia para la muestra.";
  const municipalities: string[][] = [];
  const options = municipalityOptions();
  for (const value of data.getAll("municipio")) {
    if (typeof value !== "string" || !knownOption(value, options)) {
      fields.municipio = "Municipio no reconocido.";
      continue;
    }
    const parts = decodeKeyParts(value, [100, 100]);
    if (parts !== null) municipalities.push(parts);
  }
  const competence = competencyError(level, municipalities);
  if (competence !== "") fields.municipio = competence;
  if (Object.keys(fields).length > 0) {
    return { status: "error", message: "Revisa los campos marcados.", fieldErrors: fields, values: { ...submittedValues(data, ["rif","denominacion","nivel","enlace","decreto"]), ...submittedLists(data, ["municipio"]) } };
  }
  return { status: "ok", message: "Muestra: operación válida; no se guardó ninguna cuenta ni institución.", fieldErrors: {} };
}

export async function deleteSampleInstitution(_previous: FormState, data: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") return failure("No disponible.");
  for (const institution of INSTITUTIONS) {
    if (institution.rif === text(data, "rif")) {
      if (institution.blocked !== "") return failure(institution.blocked);
      return { status: "ok", message: "Muestra: no se eliminó ningún registro.", fieldErrors: {} };
    }
  }
  return failure("Institución no reconocida.");
}
