import { expect, it, vi } from "vitest";
import { requireViewSession } from "../authenticated-view";
import { deleteExperience } from "../db/experiences";
import { removeExperience } from "./experiences";

vi.mock("../authenticated-view");
vi.mock("../db/experiences");
vi.mock("next/cache");

async function removeRequiresPartner(): Promise<void> {
  vi.mocked(requireViewSession).mockRejectedValueOnce(new Error("Sesión no autorizada"));
  await expect(removeExperience("Paseo", "2026-12-05")).rejects.toThrow("Sesión no autorizada");
  expect(requireViewSession).toHaveBeenCalledWith(["rol_comercio", "rol_guia"]);
  expect(deleteExperience).not.toHaveBeenCalled();
}
it("comprueba la sesión del aliado antes de eliminar una experiencia", removeRequiresPartner);
