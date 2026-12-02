// Estado de los formularios: después de un error, el formulario vuelve a mostrar lo
// que se envió en lugar del valor guardado.
import { describe, expect, it } from "vitest";
import { INITIAL_FORM_STATE, fieldError, submittedListOr, submittedLists, submittedOr, submittedValues } from "./form-state";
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

function keepsCheckedBoxes(): void {
  const data = new FormData();
  data.append("modo", "a pie");
  data.append("modo", "bicicleta");
  const state: FormState = { status: "error", message: "", fieldErrors: {}, values: submittedLists(data, ["modo", "equipamiento"]) };
  expect(submittedListOr(state, "modo", ["transporte público"])).toEqual(["a pie", "bicicleta"]);
  expect(submittedListOr(state, "equipamiento", ["taquilla"])).toEqual([]);
  expect(submittedListOr(INITIAL_FORM_STATE, "modo", ["transporte público"])).toEqual(["transporte público"]);
}

function describeFormState(): void {
  it("lee el error de cada campo", readsFieldErrors);
  it("muestra lo enviado, aunque esté vacío", prefersWhatWasSubmitted);
  it("usa el valor guardado si la acción no devolvió ese campo", fallsBackToTheStoredValue);
  it("copia solo campos de texto", copiesOnlyTextFields);
  it("devuelve las casillas marcadas, también ninguna", keepsCheckedBoxes);
}

describe("estado de formulario", describeFormState);
