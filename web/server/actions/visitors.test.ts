/**
 * @file visitors.test.ts
 * @author Valeria Loreto
 * @brief Pruebas de autorización y del estado que se devuelve al corregir el formulario.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
import { expect, it, vi } from "vitest";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import { requireViewSession } from "../authenticated-view";
import { deleteVisitor, saveVisitor } from "../db/visitors";
import { removeVisitor, submitVisitor } from "./visitors";

vi.mock("../authenticated-view");
vi.mock("../db/visitors");
vi.mock("next/cache");

async function requiresAdministrator(): Promise<void> {
  vi.mocked(requireViewSession).mockRejectedValue(new Error("Acceso denegado"));
  await expect(removeVisitor(7)).rejects.toThrow("Acceso denegado");
  await expect(submitVisitor(null, INITIAL_FORM_STATE, new FormData())).rejects.toThrow("Acceso denegado");
  expect(requireViewSession).toHaveBeenNthCalledWith(1, ["rol_administrador"]);
  expect(requireViewSession).toHaveBeenNthCalledWith(2, ["rol_administrador"]);
  expect(deleteVisitor).not.toHaveBeenCalled();
  expect(saveVisitor).not.toHaveBeenCalled();
}
it("requiere una sesión administrativa antes de guardar o eliminar", requiresAdministrator);

async function keepsOnlyProfileValues(): Promise<void> {
  vi.mocked(requireViewSession).mockResolvedValue({ accountId: 7, role: "rol_administrador" });
  const form = new FormData();
  form.set("nombres", "Ana");
  form.set("password", "clave de ensayo");
  const result = await submitVisitor(null, INITIAL_FORM_STATE, form);
  expect(result.status).toBe("error");
  expect(result.values?.nombres).toBe("Ana");
  expect(result.values).not.toHaveProperty("password");
  expect(saveVisitor).not.toHaveBeenCalled();
}
it("conserva los datos del perfil al corregir un formulario y descarta la contraseña", keepsOnlyProfileValues);
