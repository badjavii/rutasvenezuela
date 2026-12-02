// Actividad de un guía en la tabla de V18 (HU-29.4): rutas a las que está adscrito,
// experiencias que dirige, contrataciones y credenciales que validó. Con cualquiera de
// ellas el gestor no lo elimina, y la vista dice cuáles lo impiden.
import { describe, expect, it } from "vitest";
import { guideActivity } from "./guide-activity";

const NONE = { routes: 0, experiences: 0, hires: 0, validations: 0 };

function summarizesWithoutActivity(): void {
  expect(guideActivity(NONE)).toEqual({ summary: "Sin actividad", blockers: null });
}

function summarizesEveryCount(): void {
  expect(guideActivity({ routes: 3, experiences: 2, hires: 9, validations: 41 })).toEqual({
    summary: "3 rutas · 2 experiencias · 9 contrataciones · 41 credenciales validadas",
    blockers: "3 rutas adscritas, 2 experiencias que dirige, 9 contrataciones y 41 credenciales que validó",
  });
}

function usesSingularForOne(): void {
  expect(guideActivity({ routes: 1, experiences: 0, hires: 1, validations: 0 })).toEqual({
    summary: "1 ruta · 1 contratación",
    blockers: "1 ruta adscrita y 1 contratación",
  });
  expect(guideActivity({ ...NONE, experiences: 1 })).toEqual({ summary: "1 experiencia", blockers: "1 experiencia que dirige" });
  expect(guideActivity({ ...NONE, validations: 1 })).toEqual({ summary: "1 credencial validada", blockers: "1 credencial que validó" });
}

function describeGuideActivity(): void {
  it("sin actividad se puede eliminar", summarizesWithoutActivity);
  it("resume cada conteo y dice qué impide eliminarlo", summarizesEveryCount);
  it("usa el singular cuando hay uno", usesSingularForOne);
}

describe("guideActivity", describeGuideActivity);
