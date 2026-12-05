/**
 * @file my-routes.test.ts
 * @author Sebastián Armas
 * @brief Frontera de sesión y mensajes de las acciones de V07 · Mis rutas (HU-25).
 */
import { beforeEach, expect, it, vi } from "vitest";
import { redirect } from "next/navigation";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import { encodeLandmarkKey } from "@/lib/landmark-key";
import { getVerifiedSession } from "../db/verified-session";
import { deleteMyRoute, saveMyRoute } from "../repositories/my-routes";
import { deleteMyRouteAction, saveMyRouteAction } from "./my-routes";
vi.mock("../db/verified-session");
vi.mock("../repositories/my-routes");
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

const session = { accountId: 4, role: "rol_visitante" } as const;
const CATEDRAL = { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Catedral de Caracas" };
const PANTEON = { state: "Distrito Capital", municipality: "Libertador", parish: "Altagracia", name: "Panteón Nacional" };
const KEY = { state: "Distrito Capital", municipality: "Libertador", name: "Murales de Catia" };

function routeForm(change: Record<string, string>, landmarks: string[]): FormData {
  const data = new FormData();
  const values: Record<string, string> = {
    nombre: "Murales de Catia", preferencia: "a pie", visibilidad: "pública", duracion_horas: "", duracion_minutos: "",
    mejor_horario: "", dificultad: "", ...change,
  };
  for (const name of Object.keys(values)) {
    data.set(name, values[name]);
  }
  for (const landmark of landmarks) {
    data.append("hito", landmark);
  }
  return data;
}

function keyForm(): FormData {
  const data = new FormData();
  data.set("ruta_estado", KEY.state);
  data.set("ruta_municipio", KEY.municipality);
  data.set("ruta_nombre", KEY.name);
  return data;
}

const BOTH = [encodeLandmarkKey(CATEDRAL), encodeLandmarkKey(PANTEON)];

async function noSession(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue({ accountId: 1, role: "rol_administrador" });
  expect((await saveMyRouteAction(INITIAL_FORM_STATE, routeForm({}, BOTH))).status).toBe("error");
  expect((await deleteMyRouteAction(INITIAL_FORM_STATE, keyForm())).status).toBe("error");
  expect(saveMyRoute).not.toHaveBeenCalled();
  expect(deleteMyRoute).not.toHaveBeenCalled();
}
it("solo un visitante con sesión arma, cambia o elimina sus rutas", noSession);

async function invalid(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  const result = await saveMyRouteAction(INITIAL_FORM_STATE, routeForm({
    nombre: "", preferencia: "en avión", visibilidad: "oculta", duracion_horas: "0", duracion_minutos: "0", mejor_horario: "25:00", dificultad: "fácil",
  }, [BOTH[0]]));
  expect(result.fieldErrors).toEqual({
    nombre: "Escribe el nombre de la ruta, hasta 100 caracteres.",
    hito: "Agrega al menos un hito de origen y uno de destino.",
    preferencia: "Elige una preferencia de transporte.",
    visibilidad: "Elige si la ruta es privada o pública.",
    duracion: "Si indicas la duración, escribe horas enteras y de 0 a 59 minutos, más de cero en total.",
    mejor_horario: "Escribe la hora como 08:30.",
    dificultad: "Elige la dificultad de la lista.",
  });
  expect(result.values?.nombre).toBe("");
  expect(saveMyRoute).not.toHaveBeenCalled();
}
it("marca cada campo inválido sin llamar al gestor", invalid);

async function created(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(saveMyRoute).mockResolvedValue(KEY);
  await saveMyRouteAction(INITIAL_FORM_STATE, routeForm({ duracion_horas: "2", duracion_minutos: "30", mejor_horario: "09:00", dificultad: "media" }, BOTH));
  expect(saveMyRoute).toHaveBeenCalledWith(session, null, {
    name: "Murales de Catia", landmarks: [CATEDRAL, PANTEON], transport: "a pie", visibility: "pública",
    durationMinutes: 150, bestStart: "09:00", difficulty: "media",
  });
  expect(redirect).toHaveBeenCalledWith("/mis-rutas?" + new URLSearchParams({ estado: KEY.state, municipio: KEY.municipality, ruta: KEY.name }).toString());
}
it("registra la ruta y abre su edición", created);

async function modified(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(saveMyRoute).mockResolvedValue(KEY);
  const data = routeForm({}, BOTH);
  data.set("ruta_estado", "Miranda");
  data.set("ruta_municipio", "Sucre");
  data.set("ruta_nombre", "Vieja");
  await saveMyRouteAction(INITIAL_FORM_STATE, data);
  expect(saveMyRoute).toHaveBeenCalledWith(session, { state: "Miranda", municipality: "Sucre", name: "Vieja" }, {
    name: "Murales de Catia", landmarks: [CATEDRAL, PANTEON], transport: "a pie", visibility: "pública",
    durationMinutes: null, bestStart: null, difficulty: null,
  });
}
it("modifica con la clave anterior y deja vacíos los detalles opcionales", modified);

async function duplicate(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(saveMyRoute).mockRejectedValue(Object.assign(new Error("duplicada"), { code: "23505", constraint: "pk_ruta_turistica" }));
  const result = await saveMyRouteAction(INITIAL_FORM_STATE, routeForm({}, BOTH));
  expect(result.fieldErrors).toEqual({
    nombre: "Ya existe una ruta llamada «Murales de Catia» con origen en Libertador, Distrito Capital. Cambia el nombre.",
  });
  vi.mocked(saveMyRoute).mockRejectedValue(Object.assign(new Error("repetido"), { code: "23505", constraint: "pk_conforma" }));
  expect((await saveMyRouteAction(INITIAL_FORM_STATE, routeForm({}, BOTH))).fieldErrors).toEqual({ hito: "Un hito no se repite en la ruta." });
  vi.mocked(saveMyRoute).mockRejectedValue(Object.assign(new Error("ajena"), { code: "P0002" }));
  expect((await saveMyRouteAction(INITIAL_FORM_STATE, routeForm({}, BOTH))).message).toBe("La ruta ya no existe en tu lista. Vuelve a Mis rutas.");
}
it("traduce el nombre repetido, el hito repetido y la ruta ajena", duplicate);

async function deleted(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  const result = await deleteMyRouteAction(INITIAL_FORM_STATE, keyForm());
  expect(deleteMyRoute).toHaveBeenCalledWith(session, KEY);
  expect(result).toEqual({ status: "ok", message: "Se eliminó «Murales de Catia» con sus hitos.", fieldErrors: {} });
}
it("elimina una ruta propia sin historial", deleted);

async function withHistory(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
  vi.mocked(deleteMyRoute).mockRejectedValue(Object.assign(new Error("historial"), { code: "23001", constraint: "fk_sobre_ruta_turistica" }));
  const result = await deleteMyRouteAction(INITIAL_FORM_STATE, keyForm());
  expect(result.message).toBe(
    "«Murales de Catia» no se elimina porque tiene recorridos registrados y su historial se conserva. Si no quieres que otros la vean, pásala a privada desde Editar.",
  );
}
it("explica que una ruta con recorridos se conserva", withHistory);
