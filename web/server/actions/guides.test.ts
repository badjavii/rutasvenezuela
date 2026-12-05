/**
 * @file guides.test.ts
 * @author Sebastián Armas
 * @brief Frontera de sesión de Contratar guía (VA-3) en V04.
 */
import { beforeEach, expect, it, vi } from "vitest";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import { encodeGuideKey } from "@/lib/guide-key";
import { getVerifiedSession } from "../db/verified-session";
import { hireGuide } from "../repositories/route-detail";
import { hireGuideAction } from "./guides";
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

function form(guide: string, date: string): FormData {
  const data = new FormData();
  data.set("guia", guide);
  data.set("fecha", date);
  return data;
}

function hire(data: FormData) {
  return hireGuideAction("Distrito Capital", "Libertador", "Ruta Fundacional", INITIAL_FORM_STATE, data);
}

const GUIDE = encodeGuideKey({ rtn: "0187", license: "L-1" });

async function noSession(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue({ accountId: 1, role: "rol_guia" });
  expect((await hire(form(GUIDE, "2026-12-10"))).status).toBe("error");
  expect(hireGuide).not.toHaveBeenCalled();
}
it("solo un visitante con sesión contrata guías", noSession);

async function invalid(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  const result = await hire(form("no es una clave", "10/12/2026"));
  expect(result.fieldErrors).toEqual({ guia: "Elige uno de los guías adscritos a la ruta.", fecha: "Elige la fecha del recorrido." });
  expect(hireGuide).not.toHaveBeenCalled();
}
it("marca el guía y la fecha inválidos sin llamar al gestor", invalid);

async function hired(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(hireGuide).mockResolvedValue(9);
  const result = await hire(form(GUIDE, "2026-12-10"));
  expect(result.status).toBe("ok");
  expect(result.message).toContain("n.º 9");
  expect(hireGuide).toHaveBeenCalledWith(session, { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional" }, { rtn: "0187", license: "L-1" }, "2026-12-10");
}
it("contrata con la sesión verificada y la ruta ligada por el servidor", hired);

async function notAssigned(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(hireGuide).mockRejectedValue(Object.assign(new Error("RR-118 detalle"), { code: "23514" }));
  const result = await hire(form(GUIDE, "2026-12-10"));
  expect(result.message).toBe("Ese guía no está adscrito a «Ruta Fundacional».");
}
it("explica el rechazo de un guía no adscrito sin detalles del gestor", notAssigned);
