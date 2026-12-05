import { expect, it } from "vitest";
import { readExperience, readExperienceDetails } from "./experiences";

function partnerForm(): FormData {
  const form = new FormData();
  const fields = {
    title: "Paseo por el museo", start: "2026-12-01", end: "2026-12-31",
    description: "Visita guiada", price: "125.50", capacity: "4", discount: "15",
    merchant: "J-EXP", guide: '["RTN-EXP","LIC-EXP"]', route: '["Estado","Municipio","Ruta"]',
  };
  for (const [key, value] of Object.entries(fields)) form.set(key, value);
  form.append("stop", '["Estado","Municipio","Parroquia","Museo"]');
  form.append("service", "J-EXP");
  return form;
}

function registrationKeepsKeys(): void {
  expect(readExperience(partnerForm())).toMatchObject({
    guide: ["RTN-EXP", "LIC-EXP"], route: ["Estado", "Municipio", "Ruta"],
    stops: [["Estado", "Municipio", "Parroquia", "Museo"]], services: ["J-EXP"], code: null,
  });
}

function missingGuideLicense(): void {
  const form = partnerForm();
  form.set("guide", '["RTN-EXP"]');
  expect(readExperience(form)).toBeNull();
}

function editPreservesPriceAndCode(): void {
  const form = partnerForm();
  form.set("code", "PASEO15");
  expect(readExperienceDetails(form)).toMatchObject({ price: "125.50", capacity: 4, code: "PASEO15" });
}

it("conserva las claves de guía, ruta, hitos y comercios", registrationKeepsKeys);
it("rechaza el alta cuando falta la licencia del guía", missingGuideLicense);
it("lee el precio y el código al editar la promoción", editPreservesPriceAndCode);
