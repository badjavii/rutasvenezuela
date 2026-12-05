/**
 * @file trips.test.ts
 * @author Sebastián Armas
 * @brief Frontera de sesión de las acciones de recorrido (HU-21) en V04 y V06.
 */
import { beforeEach, expect, it, vi } from "vitest";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import { encodeLandmarkKey } from "@/lib/landmark-key";
import { getVerifiedSession } from "../db/verified-session";
import { startTrip } from "../repositories/route-detail";
import { finishTrip, passLandmark } from "../repositories/trips";
import { finishTripAction, passLandmarkAction, startTripAction } from "./trips";
vi.mock("../db/verified-session");
vi.mock("../repositories/route-detail");
vi.mock("../repositories/trips");
vi.mock("next/cache", cacheMock);
vi.mock("next/navigation", navigationMock);

function cacheMock() {
  return { revalidatePath: vi.fn() };
}

function navigationMock() {
  return { redirect: vi.fn() };
}

function reset(): void {
  vi.resetAllMocks();
}
beforeEach(reset);

const session = { accountId: 3, role: "rol_visitante" } as const;

function form(values: Record<string, string>): FormData {
  const data = new FormData();
  for (const name of Object.keys(values)) {
    data.set(name, values[name]);
  }
  return data;
}

function routeForm(name: string): FormData {
  return form({ ruta_estado: "Distrito Capital", ruta_municipio: "Libertador", ruta_nombre: name });
}

async function noSession(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(null);
  expect((await startTripAction(INITIAL_FORM_STATE, routeForm("Ruta"))).status).toBe("error");
  vi.mocked(getVerifiedSession).mockResolvedValue({ accountId: 1, role: "rol_administrador" });
  expect((await passLandmarkAction(INITIAL_FORM_STATE, form({ recorrido: "4" }))).status).toBe("error");
  expect((await finishTripAction(INITIAL_FORM_STATE, form({ recorrido: "4", estado: "abandonado" }))).status).toBe("error");
  expect(startTrip).not.toHaveBeenCalled();
  expect(passLandmark).not.toHaveBeenCalled();
  expect(finishTrip).not.toHaveBeenCalled();
}
it("solo un visitante con sesión inicia, marca o termina recorridos", noSession);

async function invalidRoute(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  expect((await startTripAction(INITIAL_FORM_STATE, routeForm(""))).status).toBe("error");
  expect((await startTripAction(INITIAL_FORM_STATE, routeForm("x".repeat(101)))).status).toBe("error");
  expect(startTrip).not.toHaveBeenCalled();
}
it("rechaza una clave de ruta vacía o más larga que el modelo", invalidRoute);

async function started(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(startTrip).mockResolvedValue(41);
  await startTripAction(INITIAL_FORM_STATE, routeForm("Ruta Fundacional"));
  expect(startTrip).toHaveBeenCalledWith(session, { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional" });
  expect(revalidatePath).toHaveBeenCalled();
  expect(redirect).toHaveBeenCalledWith("/mis-recorridos");
}
it("inicia el recorrido y lleva a Mis recorridos", started);

async function foreign(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(startTrip).mockRejectedValue(Object.assign(new Error("detalle interno"), { code: "P0002" }));
  const result = await startTripAction(INITIAL_FORM_STATE, routeForm("Mi Pastora"));
  expect(result.status).toBe("error");
  expect(result.message).toContain("Mi Pastora");
  expect(result.message).not.toContain("detalle interno");
  expect(redirect).not.toHaveBeenCalled();
}
it("explica que una ruta ajena no se puede recorrer, sin detalles del gestor", foreign);

const LANDMARK = { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Plaza Bolívar" };

async function passed(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  const result = await passLandmarkAction(INITIAL_FORM_STATE, form({ recorrido: "41", hito: encodeLandmarkKey(LANDMARK) }));
  expect(result.status).toBe("ok");
  expect(passLandmark).toHaveBeenCalledWith(session, 41, LANDMARK);
  vi.mocked(passLandmark).mockRejectedValue(Object.assign(new Error("dup"), { code: "23505" }));
  expect((await passLandmarkAction(INITIAL_FORM_STATE, form({ recorrido: "41", hito: encodeLandmarkKey(LANDMARK) }))).message)
    .toBe("Ya pasaste por Plaza Bolívar en este recorrido.");
  expect((await passLandmarkAction(INITIAL_FORM_STATE, form({ recorrido: "0", hito: encodeLandmarkKey(LANDMARK) }))).status).toBe("error");
}
it("registra el paso por un hito y explica el paso repetido", passed);

async function finished(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  expect((await finishTripAction(INITIAL_FORM_STATE, form({ recorrido: "41", estado: "abandonado" }))).status).toBe("ok");
  expect(finishTrip).toHaveBeenCalledWith(session, 41, "abandonado");
  vi.mocked(finishTrip).mockRejectedValue(Object.assign(new Error("RR-115"), { code: "23514" }));
  expect((await finishTripAction(INITIAL_FORM_STATE, form({ recorrido: "41", estado: "completado" }))).message).toContain("falta pasar");
  expect((await finishTripAction(INITIAL_FORM_STATE, form({ recorrido: "41", estado: "otro" }))).status).toBe("error");
}
it("termina el recorrido y explica que faltan hitos para completarlo", finished);
