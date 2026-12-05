/**
 * @file trips.test.ts
 * @author Sebastián Armas
 * @brief Frontera de sesión de Iniciar recorrido (HU-21) en V04.
 */
import { beforeEach, expect, it, vi } from "vitest";
import { revalidatePath } from "next/cache";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import { getVerifiedSession } from "../db/verified-session";
import { startTrip } from "../repositories/route-detail";
import { startTripAction } from "./trips";
vi.mock("../db/verified-session");
vi.mock("../repositories/route-detail");
vi.mock("next/cache", cacheMock);

function cacheMock() {
  return { revalidatePath: vi.fn() };
}

function reset(): void {
  vi.resetAllMocks();
}
beforeEach(reset);

const session = { accountId: 3, role: "rol_visitante" } as const;

function form(name: string): FormData {
  const data = new FormData();
  data.set("ruta_estado", "Distrito Capital");
  data.set("ruta_municipio", "Libertador");
  data.set("ruta_nombre", name);
  return data;
}

async function noSession(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(null);
  expect((await startTripAction(INITIAL_FORM_STATE, form("Ruta"))).status).toBe("error");
  vi.mocked(getVerifiedSession).mockResolvedValue({ accountId: 1, role: "rol_administrador" });
  expect((await startTripAction(INITIAL_FORM_STATE, form("Ruta"))).status).toBe("error");
  expect(startTrip).not.toHaveBeenCalled();
}
it("solo un visitante con sesión inicia recorridos", noSession);

async function invalid(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  expect((await startTripAction(INITIAL_FORM_STATE, form(""))).status).toBe("error");
  expect((await startTripAction(INITIAL_FORM_STATE, form("x".repeat(101)))).status).toBe("error");
  expect(startTrip).not.toHaveBeenCalled();
}
it("rechaza una clave de ruta vacía o más larga que el modelo", invalid);

async function started(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(startTrip).mockResolvedValue(41);
  const result = await startTripAction(INITIAL_FORM_STATE, form("Ruta Fundacional"));
  expect(result.status).toBe("ok");
  expect(result.message).toContain("41");
  expect(startTrip).toHaveBeenCalledWith(session, { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional" });
  expect(revalidatePath).toHaveBeenCalled();
}
it("inicia el recorrido con la sesión verificada", started);

async function foreign(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(startTrip).mockRejectedValue(Object.assign(new Error("detalle interno"), { code: "P0002" }));
  const result = await startTripAction(INITIAL_FORM_STATE, form("Mi Pastora"));
  expect(result.status).toBe("error");
  expect(result.message).toContain("Mi Pastora");
  expect(result.message).not.toContain("detalle interno");
}
it("explica que una ruta ajena no se puede recorrer, sin detalles del gestor", foreign);
