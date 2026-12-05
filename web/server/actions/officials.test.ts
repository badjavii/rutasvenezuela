/**
 * @file officials.test.ts
 * @author Valeria Loreto
 * @brief Prueba el acceso administrativo y los errores de traslado en V18 (HU-26).
 */
import { beforeEach, expect, it, vi } from "vitest";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import { requireViewSession } from "../authenticated-view";
import { deleteOfficial, saveOfficial } from "../db/officials";
import { removeOfficial, submitOfficial } from "./officials";

vi.mock("../authenticated-view");
vi.mock("../db/officials");
vi.mock("next/cache");
beforeEach(vi.resetAllMocks);

async function checksSessionBeforeWrites(): Promise<void> {
  vi.mocked(requireViewSession).mockRejectedValue(new Error("Acceso denegado"));
  await expect(submitOfficial(null, INITIAL_FORM_STATE, new FormData())).rejects.toThrow("Acceso denegado");
  await expect(removeOfficial(8)).rejects.toThrow("Acceso denegado");
  expect(requireViewSession).toHaveBeenNthCalledWith(1, ["rol_administrador"]);
  expect(requireViewSession).toHaveBeenNthCalledWith(2, ["rol_administrador"]);
  expect(saveOfficial).not.toHaveBeenCalled();
  expect(deleteOfficial).not.toHaveBeenCalled();
}
it("comprueba la sesión de administrador para guardar y para eliminar", checksSessionBeforeWrites);

async function explainsInstitutionConflict(): Promise<void> {
  const admin = { accountId: 9, role: "rol_administrador" } as const;
  vi.mocked(requireViewSession).mockResolvedValue(admin);
  vi.mocked(saveOfficial).mockRejectedValue(Object.assign(new Error("RR-90: competencia territorial"), { code: "23514" }));
  const form = new FormData();
  form.set("cedula_funcionario", "F-8");
  form.set("nombre_funcionario", "Ana Gil");
  form.set("cargo", "Coordinadora");
  form.set("rif_institucional", "G-26B");
  form.set("password", "");
  const result = await submitOfficial(8, INITIAL_FORM_STATE, form);
  expect(result.status).toBe("error");
  expect(result.message).toContain("competencia");
  expect(result.values?.rif_institucional).toBe("G-26B");
  expect(result.values).not.toHaveProperty("password");
  expect(saveOfficial).toHaveBeenCalledWith(admin, 8, result.values, null);
}
it("explica el rechazo del traslado y conserva la institución elegida para corregirla", explainsInstitutionConflict);
