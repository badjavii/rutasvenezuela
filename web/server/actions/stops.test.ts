/**
 * @file stops.test.ts
 * @author Sebastián Armas
 * @brief Frontera de sesión y mensajes de V16 · Paradas (HU-16).
 */
import { beforeEach, expect, it, vi } from "vitest";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import { encodeLandmarkKey } from "@/lib/landmark-key";
import { encodeSegmentKey } from "@/lib/segment-key";
import { getVerifiedSession } from "../db/verified-session";
import { deleteStop, saveStop } from "../repositories/stops";
import { deleteStopAction, saveStopAction } from "./stops";
vi.mock("../db/verified-session");
vi.mock("../repositories/stops");
vi.mock("next/cache", cacheMock);
vi.mock("next/navigation", navigationMock);

function cacheMock() {
  return { revalidatePath: vi.fn() };
}

function navigationMock() {
  return { redirect: vi.fn() };
}

const session = { accountId: 1, role: "rol_administrador" } as const;

function reset(): void {
  vi.resetAllMocks();
  vi.mocked(getVerifiedSession).mockResolvedValue(session);
}
beforeEach(reset);

const BARALT = { state: "Distrito Capital", municipality: "Libertador", name: "Av. Baralt" };
const PLAZA = { state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Plaza Bolívar" };

function form(values: Record<string, string | string[]>): FormData {
  const data = new FormData();
  for (const name of Object.keys(values)) {
    const value = values[name];
    if (Array.isArray(value)) {
      for (const item of value) {
        data.append(name, item);
      }
    } else {
      data.set(name, value);
    }
  }
  return data;
}

function stopForm(change: Record<string, string | string[]>): FormData {
  return form({
    codigo: "MB-BAR-03", nombre: "Parada Baralt", modalidad: "autobús", estado_parada: "activa", tarifa: "3,50", frecuencia: "12",
    aforo: "60", adecuacion: "media", horario: ["lunes|05:30|21:00", "sábado|07:00|19:00"], equipamiento: ["taquilla"],
    tramo: encodeSegmentKey({ road: BARALT, number: 2 }), latitud: "10.503", longitud: "-66,91", elevacion: "905",
    cercano: [encodeLandmarkKey(PLAZA)], ...change,
  });
}

function failure(code: string, change: Record<string, unknown>): Error {
  return Object.assign(new Error("detalle interno"), { code: code, ...change });
}

async function noSession(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue({ accountId: 2, role: "rol_guia" });
  expect((await saveStopAction(INITIAL_FORM_STATE, stopForm({}))).status).toBe("error");
  expect((await deleteStopAction(INITIAL_FORM_STATE, form({ parada: "MB-BAR-03" }))).status).toBe("error");
  expect(saveStop).not.toHaveBeenCalled();
  expect(deleteStop).not.toHaveBeenCalled();
}
it("solo el administrador cambia paradas", noSession);

async function registered(): Promise<void> {
  await saveStopAction(INITIAL_FORM_STATE, stopForm({}));
  expect(saveStop).toHaveBeenCalledWith(session, null, {
    code: "MB-BAR-03", name: "Parada Baralt", modality: "autobús", status: "activa", fare: 3.5, frequency: 12, capacity: 60,
    adequacy: "media", equipment: ["taquilla"], latitude: 10.503, longitude: -66.91, elevation: 905,
    segment: { road: BARALT, number: 2 },
    schedule: [{ day: "lunes", opens: "05:30", closes: "21:00" }, { day: "sábado", opens: "07:00", closes: "19:00" }],
    nearby: [PLAZA],
  });
  expect(revalidatePath).toHaveBeenCalledWith("/admin/vias/paradas");
  expect(redirect).toHaveBeenCalledWith("/admin/vias/paradas?editar=MB-BAR-03");
  await saveStopAction(INITIAL_FORM_STATE, stopForm({ parada_codigo: "MB-BAR-02" }));
  expect(vi.mocked(saveStop).mock.calls[1][1]).toBe("MB-BAR-02");
}
it("registra o modifica la parada y abre su edición", registered);

async function invalid(): Promise<void> {
  const result = await saveStopAction(INITIAL_FORM_STATE, stopForm({ tarifa: "tres", horario: [], tramo: "", aforo: "0,5" }));
  expect(result.fieldErrors.tarifa).toBe("Escribe la tarifa en bolívares, por ejemplo 3,50.");
  expect(result.fieldErrors.horario).toBe("Agrega al menos una franja de horario.");
  expect(result.fieldErrors.tramo).toBe("Elige la vía y el tramo de la parada.");
  expect(result.fieldErrors.aforo).toBe("Escribe el aforo como un número entero de personas.");
  expect(result.values?.tarifa).toBe("tres");
  expect(saveStop).not.toHaveBeenCalled();
}
it("valida el formulario antes de llamar al gestor", invalid);

async function rejected(): Promise<void> {
  vi.mocked(saveStop).mockRejectedValue(failure("23505", { constraint: "pk_parada_transporte" }));
  expect((await saveStopAction(INITIAL_FORM_STATE, stopForm({}))).fieldErrors.codigo)
    .toBe("Ya existe una parada con el código MB-BAR-03. Cada parada tiene su propio código oficial de terminal.");
  vi.mocked(saveStop).mockRejectedValue(failure("23514", { message: "La parada MB-BAR-03 debe estar en una vía habilitada, y la vía Av. Baralt no lo está." }));
  expect((await saveStopAction(INITIAL_FORM_STATE, stopForm({}))).fieldErrors.tramo)
    .toBe("Av. Baralt no está habilitada. Elige un tramo de una vía habilitada.");
  vi.mocked(saveStop).mockRejectedValue(failure("23514", { message: "RR-101: el horario se cruza con otro." }));
  expect((await saveStopAction(INITIAL_FORM_STATE, stopForm({}))).fieldErrors.horario)
    .toBe("Dos franjas del mismo día se cruzan. Ajusta sus horas.");
  vi.mocked(saveStop).mockRejectedValue(failure("23514", { constraint: "ck_ubicacion_geografica_latitud" }));
  expect((await saveStopAction(INITIAL_FORM_STATE, stopForm({}))).fieldErrors.latitud).toBe("La latitud va de -90 a 90.");
  vi.mocked(saveStop).mockRejectedValue(failure("23514", { constraint: "ck_parada_transporte_frecuencia" }));
  expect((await saveStopAction(INITIAL_FORM_STATE, stopForm({}))).fieldErrors.frecuencia).toBe("La frecuencia de paso debe ser mayor que cero.");
  vi.mocked(saveStop).mockRejectedValue(failure("P0002", {}));
  const gone = await saveStopAction(INITIAL_FORM_STATE, stopForm({ parada_codigo: "MB-BAR-02" }));
  expect(gone.message).toBe("La parada MB-BAR-02 ya no existe. Vuelve a la lista.");
  expect(gone.message).not.toContain("detalle interno");
  expect(redirect).not.toHaveBeenCalled();
}
it("explica el código repetido, la vía cerrada, los horarios cruzados y los rangos", rejected);

async function deleted(): Promise<void> {
  expect((await deleteStopAction(INITIAL_FORM_STATE, form({ parada: "MB-BAR-03" }))).message).toBe("Se eliminó la parada MB-BAR-03.");
  expect(deleteStop).toHaveBeenCalledWith(session, "MB-BAR-03");
  vi.mocked(deleteStop).mockRejectedValue(failure("23503", { constraint: "fk_usa_parada" }));
  expect((await deleteStopAction(INITIAL_FORM_STATE, form({ parada: "MB-BAR-03" }))).message)
    .toBe("La parada MB-BAR-03 no se elimina porque forma parte de una ruta. Quítala de la secuencia de la ruta antes de eliminarla.");
  expect((await deleteStopAction(INITIAL_FORM_STATE, form({ parada: "" }))).status).toBe("error");
}
it("elimina la parada o explica que una ruta la usa", deleted);
