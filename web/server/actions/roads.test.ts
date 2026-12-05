/**
 * @file roads.test.ts
 * @author Sebastián Armas
 * @brief Frontera de sesión y mensajes de V16 · Vías y Tramos y conexiones (HU-15 y HU-35).
 */
import { beforeEach, expect, it, vi } from "vitest";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import { encodeRoadKey, encodeSegmentKey } from "@/lib/segment-key";
import { getVerifiedSession } from "../db/verified-session";
import { addSegment, deleteRoad, deleteSegment, saveRoad, saveSegment } from "../repositories/roads";
import { addSegmentAction, deleteRoadAction, deleteSegmentAction, saveRoadAction, saveSegmentAction } from "./roads";
vi.mock("../db/verified-session");
vi.mock("../repositories/roads");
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

const URDANETA = { state: "Distrito Capital", municipality: "Libertador", name: "Av. Urdaneta" };
const BARALT = { state: "Distrito Capital", municipality: "Libertador", name: "Av. Baralt" };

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

function roadForm(change: Record<string, string | string[]>): FormData {
  return form({
    nombre: "Av. Urdaneta", estado: "Distrito Capital", municipio: "Libertador", tipo: "avenida",
    terreno: "Asfalto", estado_via: "habilitada", modo: ["a pie", "transporte público"], ...change,
  });
}

function failure(code: string, change: Record<string, unknown>): Error {
  return Object.assign(new Error("detalle interno"), { code: code, ...change });
}

async function noSession(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue({ accountId: 4, role: "rol_visitante" });
  expect((await saveRoadAction(INITIAL_FORM_STATE, roadForm({}))).status).toBe("error");
  expect((await deleteRoadAction(INITIAL_FORM_STATE, form({ via: encodeRoadKey(URDANETA) }))).status).toBe("error");
  expect((await addSegmentAction(INITIAL_FORM_STATE, form({ via: encodeRoadKey(URDANETA) }))).status).toBe("error");
  expect((await saveSegmentAction(INITIAL_FORM_STATE, form({ tramo: encodeSegmentKey({ road: URDANETA, number: 1 }) }))).status).toBe("error");
  expect((await deleteSegmentAction(INITIAL_FORM_STATE, form({ tramo: encodeSegmentKey({ road: URDANETA, number: 1 }) }))).status).toBe("error");
  expect(saveRoad).not.toHaveBeenCalled();
  expect(deleteRoad).not.toHaveBeenCalled();
  expect(addSegment).not.toHaveBeenCalled();
  expect(saveSegment).not.toHaveBeenCalled();
  expect(deleteSegment).not.toHaveBeenCalled();
}
it("solo el administrador cambia vías y tramos", noSession);

async function registered(): Promise<void> {
  await saveRoadAction(INITIAL_FORM_STATE, roadForm({}));
  expect(saveRoad).toHaveBeenCalledWith(session, null, {
    key: URDANETA, type: "avenida", terrain: "Asfalto", status: "habilitada", modes: ["a pie", "transporte público"],
  });
  expect(revalidatePath).toHaveBeenCalledWith("/admin/vias");
  expect(redirect).toHaveBeenCalledWith("/admin/vias?" + new URLSearchParams({ editar: encodeRoadKey(URDANETA) }).toString());
}
it("registra la vía y abre su edición", registered);

async function renamed(): Promise<void> {
  const data = roadForm({ via_estado: "Distrito Capital", via_municipio: "Libertador", via_nombre: "Av. Baralt" });
  await saveRoadAction(INITIAL_FORM_STATE, data);
  expect(vi.mocked(saveRoad).mock.calls[0][1]).toEqual(BARALT);
}
it("modifica la vía con la clave que tenía", renamed);

async function invalid(): Promise<void> {
  const result = await saveRoadAction(INITIAL_FORM_STATE, roadForm({ nombre: "", modo: [], tipo: "autopista" }));
  expect(result.status).toBe("error");
  expect(result.fieldErrors.nombre).toBe("Escribe el nombre de la vía.");
  expect(result.fieldErrors.modo).toBe("Elige al menos un modo de recorrido.");
  expect(result.values?.tipo).toBe("autopista");
  expect(saveRoad).not.toHaveBeenCalled();
}
it("valida el formulario antes de llamar al gestor", invalid);

async function duplicate(): Promise<void> {
  vi.mocked(saveRoad).mockRejectedValue(failure("23505", { constraint: "pk_via" }));
  const result = await saveRoadAction(INITIAL_FORM_STATE, roadForm({}));
  expect(result.fieldErrors.nombre).toBe("Ya existe «Av. Urdaneta» en Libertador, Distrito Capital. El mismo nombre se acepta en otro municipio.");
  expect(result.values?.nombre).toBe("Av. Urdaneta");
  expect(redirect).not.toHaveBeenCalled();
  vi.mocked(saveRoad).mockRejectedValue(failure("23514", { message: "RR-30: la vía debe tener al menos un modo permitido." }));
  expect((await saveRoadAction(INITIAL_FORM_STATE, roadForm({}))).fieldErrors.modo).toBe("Elige al menos un modo de recorrido.");
  vi.mocked(saveRoad).mockRejectedValue(failure("23503", { constraint: "fk_via_municipio" }));
  expect((await saveRoadAction(INITIAL_FORM_STATE, roadForm({}))).message).toBe("El municipio Libertador de Distrito Capital ya no existe. Elige otro.");
  vi.mocked(saveRoad).mockRejectedValue(failure("P0002", {}));
  expect((await saveRoadAction(INITIAL_FORM_STATE, roadForm({}))).message).not.toContain("detalle interno");
}
it("explica la vía repetida, sin modos o en un municipio que ya no existe", duplicate);

async function deleted(): Promise<void> {
  const data = form({ via: encodeRoadKey(URDANETA) });
  expect((await deleteRoadAction(INITIAL_FORM_STATE, data)).message).toBe("Se eliminó «Av. Urdaneta» con sus tramos.");
  expect(deleteRoad).toHaveBeenCalledWith(session, URDANETA);
  vi.mocked(deleteRoad).mockRejectedValue(failure("23503", { constraint: "fk_esta_en_tramo" }));
  expect((await deleteRoadAction(INITIAL_FORM_STATE, data)).message).toBe("«Av. Urdaneta» no se elimina porque tiene paradas en sus tramos.");
  vi.mocked(deleteRoad).mockRejectedValue(failure("23503", { constraint: "fk_afecta_tramo_tramo" }));
  expect((await deleteRoadAction(INITIAL_FORM_STATE, data)).message).toBe("«Av. Urdaneta» no se elimina porque tiene incidencias en sus tramos.");
  vi.mocked(deleteRoad).mockRejectedValue(failure("23001", { constraint: "fk_se_ubica_en_tramo" }));
  expect((await deleteRoadAction(INITIAL_FORM_STATE, data)).message).toBe("«Av. Urdaneta» no se elimina porque tiene hitos en sus tramos.");
  expect((await deleteRoadAction(INITIAL_FORM_STATE, form({ via: "x" }))).status).toBe("error");
}
it("elimina la vía o explica qué la conserva", deleted);

async function segmentAdded(): Promise<void> {
  vi.mocked(addSegment).mockResolvedValue(5);
  const result = await addSegmentAction(INITIAL_FORM_STATE, form({ via: encodeRoadKey(URDANETA) }));
  expect(result).toEqual({ status: "ok", message: "Se agregó el tramo 5 a Av. Urdaneta.", fieldErrors: {} });
  expect(revalidatePath).toHaveBeenCalledWith("/admin/vias/tramos");
}
it("agrega un tramo e indica su número", segmentAdded);

const OWN = encodeSegmentKey({ road: URDANETA, number: 2 });

async function segmentSaved(): Promise<void> {
  const data = form({ tramo: OWN, escalinata: "si", conexion: [encodeSegmentKey({ road: BARALT, number: 1 })] });
  expect((await saveSegmentAction(INITIAL_FORM_STATE, data)).message).toBe("Se guardó el tramo 2 de Av. Urdaneta.");
  expect(saveSegment).toHaveBeenCalledWith(session, { road: URDANETA, number: 2 }, {
    hasStairs: true, hasSlope: false, connections: [{ road: BARALT, number: 1 }],
  });
}
it("guarda escalinata, desnivel y conexiones del tramo", segmentSaved);

async function selfLink(): Promise<void> {
  const data = form({ tramo: OWN, desnivel: "si", conexion: [OWN] });
  const result = await saveSegmentAction(INITIAL_FORM_STATE, data);
  expect(result.message).toBe("No se puede conectar el tramo 2 de Av. Urdaneta consigo mismo. Una conexión une dos tramos distintos.");
  expect(result.values).toEqual({ desnivel: "[\"si\"]", escalinata: "[]", conexion: JSON.stringify([OWN]) });
  expect(saveSegment).not.toHaveBeenCalled();
  vi.mocked(saveSegment).mockRejectedValue(failure("23503", {}));
  const missing = await saveSegmentAction(INITIAL_FORM_STATE, form({ tramo: OWN, conexion: [encodeSegmentKey({ road: BARALT, number: 9 })] }));
  expect(missing.message).toBe("Un tramo elegido ya no existe. Vuelve a cargar la página.");
}
it("explica la conexión de un tramo consigo mismo o con uno que ya no existe", selfLink);

async function segmentDeleted(): Promise<void> {
  const data = form({ tramo: OWN });
  expect((await deleteSegmentAction(INITIAL_FORM_STATE, data)).message).toBe("Se eliminó el tramo 2 de Av. Urdaneta con sus conexiones.");
  vi.mocked(deleteSegment).mockRejectedValue(failure("23514", { message: "RR-29: la vía debe tener al menos un tramo." }));
  expect((await deleteSegmentAction(INITIAL_FORM_STATE, data)).message).toBe("Av. Urdaneta debe tener al menos un tramo. Para quitarlo, elimina la vía.");
  vi.mocked(deleteSegment).mockRejectedValue(failure("23503", { constraint: "fk_esta_en_tramo" }));
  expect((await deleteSegmentAction(INITIAL_FORM_STATE, data)).message).toBe("El tramo 2 de Av. Urdaneta no se elimina porque tiene paradas.");
}
it("elimina el tramo o explica por qué se conserva", segmentDeleted);
