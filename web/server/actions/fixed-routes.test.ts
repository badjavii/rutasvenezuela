/**
 * @file fixed-routes.test.ts
 * @author Sebastián Armas
 * @brief Frontera de sesión y mensajes de las acciones de V17 (HU-17 y HU-28).
 */
import { beforeEach, expect, it, vi } from "vitest";
import { redirect } from "next/navigation";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import { encodeGuideKey } from "@/lib/guide-key";
import { encodeRouteElement } from "@/lib/route-element";
import { getVerifiedSession } from "../db/verified-session";
import { deleteFixedRoute, saveFixedRoute } from "../repositories/fixed-routes";
import { deleteFixedRouteAction, saveFixedRouteAction } from "./fixed-routes";
vi.mock("../db/verified-session");
vi.mock("../repositories/fixed-routes");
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

const session = { accountId: 1, role: "rol_administrador" } as const;
const PLAZA = { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Plaza Bolívar" };
const PANTEON = { state: "Distrito Capital", municipality: "Libertador", parish: "Altagracia", name: "Panteón Nacional" };
const GUIDE = { rtn: "0187-2214", license: "LIC-DC-5530" };

function routeForm(change: Record<string, string>, elements: string[]): FormData {
  const data = new FormData();
  const values: Record<string, string> = { nombre: "Ruta Fundacional", duracion_horas: "3", duracion_minutos: "20", mejor_horario: "08:00", dificultad: "baja", ...change };
  for (const name of Object.keys(values)) {
    data.set(name, values[name]);
  }
  for (const element of elements) {
    data.append("elemento", element);
  }
  data.append("guia", encodeGuideKey(GUIDE));
  return data;
}

const HITO_A = encodeRouteElement({ kind: "hito", landmark: PLAZA });
const STOP = encodeRouteElement({ kind: "parada", terminalCode: "MET-L1-CAP" });
const HITO_B = encodeRouteElement({ kind: "hito", landmark: PANTEON });

async function noSession(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue({ accountId: 2, role: "rol_visitante" });
  expect((await saveFixedRouteAction(INITIAL_FORM_STATE, routeForm({}, [HITO_A, HITO_B]))).status).toBe("error");
  expect((await deleteFixedRouteAction(INITIAL_FORM_STATE, routeForm({}, []))).status).toBe("error");
  expect(saveFixedRoute).not.toHaveBeenCalled();
  expect(deleteFixedRoute).not.toHaveBeenCalled();
}
it("solo el administrador registra, modifica o elimina rutas fijas", noSession);

async function invalid(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  const result = await saveFixedRouteAction(INITIAL_FORM_STATE, routeForm({ duracion_horas: "", duracion_minutos: "", mejor_horario: "", dificultad: "fácil" }, [HITO_A, STOP]));
  expect(result.fieldErrors).toEqual({
    duracion: "La ruta fija necesita una duración estimada mayor que cero.",
    mejor_horario: "La ruta fija necesita su mejor horario de inicio.",
    dificultad: "La ruta fija necesita su dificultad.",
    elemento: "La ruta necesita un hito de origen y uno de destino: el primero y el último deben ser hitos.",
  });
  expect(saveFixedRoute).not.toHaveBeenCalled();
}
it("pide los datos de la ruta fija y que empiece y termine en hitos", invalid);

async function created(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  const key = { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional" };
  vi.mocked(saveFixedRoute).mockResolvedValue(key);
  await saveFixedRouteAction(INITIAL_FORM_STATE, routeForm({}, [HITO_A, STOP, HITO_B]));
  expect(saveFixedRoute).toHaveBeenCalledWith(session, null, {
    name: "Ruta Fundacional", durationMinutes: 200, bestStart: "08:00", difficulty: "baja",
    elements: [{ kind: "hito", landmark: PLAZA }, { kind: "parada", terminalCode: "MET-L1-CAP" }, { kind: "hito", landmark: PANTEON }],
    guides: [GUIDE],
  });
  expect(redirect).toHaveBeenCalledWith("/admin/rutas?estado=Distrito+Capital&municipio=Libertador&ruta=Ruta+Fundacional");
}
it("registra la ruta y lleva a su edición", created);

async function duplicated(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(saveFixedRoute).mockRejectedValue(Object.assign(new Error("dup"), { code: "23505", constraint: "pk_ruta_turistica" }));
  const result = await saveFixedRouteAction(INITIAL_FORM_STATE, routeForm({}, [HITO_A, HITO_B]));
  expect(result.fieldErrors.nombre).toContain("Ya existe «Ruta Fundacional» con origen en Libertador, Distrito Capital");
  vi.mocked(saveFixedRoute).mockRejectedValue(Object.assign(new Error("RR-110: en la ruta ..."), { code: "23514" }));
  expect((await saveFixedRouteAction(INITIAL_FORM_STATE, routeForm({}, [HITO_A, HITO_B]))).fieldErrors.elemento).toBe("Cada parada debe ir entre dos hitos.");
  vi.mocked(saveFixedRoute).mockRejectedValue(Object.assign(new Error("RR-117: el guía ..."), { code: "23514" }));
  expect((await saveFixedRouteAction(INITIAL_FORM_STATE, routeForm({}, [HITO_A, HITO_B]))).fieldErrors.guia).toContain("no trabaja en Libertador");
  expect(redirect).not.toHaveBeenCalled();
}
it("explica el nombre repetido, la parada mal ubicada y el guía fuera de zona", duplicated);

async function withHistory(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(deleteFixedRoute).mockRejectedValue(Object.assign(new Error("historial"), { code: "23503", constraint: "fk_sobre_ruta_turistica" }));
  const data = new FormData();
  data.set("ruta_estado", "Distrito Capital");
  data.set("ruta_municipio", "Libertador");
  data.set("ruta_nombre", "Ruta Fundacional");
  const result = await deleteFixedRouteAction(INITIAL_FORM_STATE, data);
  expect(result.message).toBe("«Ruta Fundacional» no se elimina porque tiene recorridos. Las rutas con historial se conservan.");
  vi.mocked(deleteFixedRoute).mockResolvedValue();
  await deleteFixedRouteAction(INITIAL_FORM_STATE, data);
  expect(redirect).toHaveBeenCalledWith("/admin/rutas");
}
it("no elimina una ruta con historial y explica cuál", withHistory);
