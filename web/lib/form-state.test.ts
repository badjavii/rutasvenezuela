// Estado de los formularios: después de un error, el formulario vuelve a mostrar lo
// que se envió en lugar del valor guardado.
import { describe, expect, it } from "vitest";
import { INITIAL_FORM_STATE, fieldError, submittedOr, submittedValues } from "./form-state";
import type { FormState } from "./form-state";

const rejected: FormState = {
  status: "error",
  message: "Revisa los campos marcados.",
  fieldErrors: { nombre: "Ya existe una ruta con ese nombre." },
  values: { nombre: "Caracas de los techos rojos", dificultad: "" },
};

function readsFieldErrors(): void {
  expect(fieldError(rejected, "nombre")).toBe("Ya existe una ruta con ese nombre.");
  expect(fieldError(rejected, "hito")).toBe("");
}

function prefersWhatWasSubmitted(): void {
  expect(submittedOr(rejected, "nombre", "Murales de Catia")).toBe("Caracas de los techos rojos");
  expect(submittedOr(rejected, "dificultad", "Media")).toBe("");
}

function fallsBackToTheStoredValue(): void {
  expect(submittedOr(rejected, "mejor_horario", "09:00")).toBe("09:00");
  expect(submittedOr(INITIAL_FORM_STATE, "nombre", "Murales de Catia")).toBe("Murales de Catia");
}

function copiesOnlyTextFields(): void {
  const data = new FormData();
  data.append("nombre", "Iglesias del centro");
  data.append("foto", new Blob(["x"]), "foto.png");
  expect(submittedValues(data, ["nombre", "foto", "dificultad"])).toEqual({ nombre: "Iglesias del centro" });
}

function describeFormState(): void {
  it("lee el error de cada campo", readsFieldErrors);
  it("muestra lo enviado, aunque esté vacío", prefersWhatWasSubmitted);
  it("usa el valor guardado si la acción no devolvió ese campo", fallsBackToTheStoredValue);
  it("copia solo campos de texto", copiesOnlyTextFields);
}

describe("estado de formulario", describeFormState);
