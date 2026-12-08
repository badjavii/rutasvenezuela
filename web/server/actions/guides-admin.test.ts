/**
 * @file guides-admin.test.ts
 * @author Sebastián Armas
 * @brief Frontera de sesión y mensajes de V18 · Guías (HU-29).
 */
import { beforeEach, expect, it, vi } from "vitest";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import { encodeGuideKey } from "@/lib/guide-key";
import { encodeKeyParts } from "@/lib/key-parts";
import { getVerifiedSession } from "../db/verified-session";
import { deleteGuide, saveGuide } from "../repositories/guides";
import { deleteGuideAction, saveGuideAction } from "./guides-admin";
vi.mock("../db/verified-session");
vi.mock("../repositories/guides");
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

const KEY = { rtn: "0187-2214", license: "LIC-DC-5530" };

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

function guideForm(change: Record<string, string | string[]>): FormData {
  return form({
    rtn: "0187-2214", licencia: "LIC-DC-5530", acreditacion: "INATUR", anios: "8", tarifa: "320,50",
    especialidad: ["historia"], idioma: ["español", "inglés"], municipio: [encodeKeyParts(["Miranda", "Sucre"])],
    contrasena: "clave-del-guia", ...change,
  });
}

function failure(code: string, change: Record<string, unknown>): Error {
  return Object.assign(new Error("detalle interno"), { code: code, ...change });
}

async function noSession(): Promise<void> {
  vi.mocked(getVerifiedSession).mockResolvedValue({ accountId: 2, role: "rol_guia" });
  expect((await saveGuideAction(INITIAL_FORM_STATE, guideForm({}))).status).toBe("error");
  expect((await deleteGuideAction(INITIAL_FORM_STATE, form({ guia: encodeGuideKey(KEY) }))).status).toBe("error");
  expect(saveGuide).not.toHaveBeenCalled();
  expect(deleteGuide).not.toHaveBeenCalled();
}
it("solo el administrador cambia guías", noSession);

async function registered(): Promise<void> {
  await saveGuideAction(INITIAL_FORM_STATE, guideForm({}));
  expect(saveGuide).toHaveBeenCalledWith(session, null, {
    key: KEY, accreditation: "INATUR", years: 8, hourlyRate: 320.5, specialties: ["historia"], languages: ["español", "inglés"],
    zone: [{ state: "Miranda", municipality: "Sucre" }], password: "clave-del-guia",
  });
  expect(revalidatePath).toHaveBeenCalledWith("/admin/actores/guias");
  expect(redirect).toHaveBeenCalledWith("/admin/actores/guias?" + new URLSearchParams({ editar: encodeGuideKey(KEY) }).toString());
}
it("registra el guía y abre su edición", registered);

async function edited(): Promise<void> {
  await saveGuideAction(INITIAL_FORM_STATE, guideForm({ guia_rtn: "0187-0000", guia_licencia: "LIC-OLD", contrasena: "" }));
  const call = vi.mocked(saveGuide).mock.calls[0];
  expect(call[1]).toEqual({ rtn: "0187-0000", license: "LIC-OLD" });
  expect(call[2].password).toBeNull();
}
it("al editar, la contraseña vacía conserva la que tiene", edited);

async function invalid(): Promise<void> {
  const result = await saveGuideAction(INITIAL_FORM_STATE, guideForm({ anios: "-1", tarifa: "0", especialidad: [], idioma: [], municipio: [], contrasena: "" }));
  expect(result.fieldErrors).toEqual({
    anios: "Escribe los años como un número entero, 0 o más.",
    tarifa: "La tarifa es mayor que cero, por ejemplo 320,00.",
    especialidad: "Agrega al menos una especialidad.",
    idioma: "Agrega al menos un idioma.",
    municipio: "Asigna al menos un municipio.",
    contrasena: "Escribe la contraseña de su cuenta.",
  });
  expect(result.values?.anios).toBe("-1");
  expect(saveGuide).not.toHaveBeenCalled();
}
it("valida el formulario antes de llamar al gestor", invalid);

async function rejected(): Promise<void> {
  vi.mocked(saveGuide).mockRejectedValue(failure("23505", {}));
  expect((await saveGuideAction(INITIAL_FORM_STATE, guideForm({}))).fieldErrors.rtn).toBe("Ya hay un guía con ese registro y esa licencia.");
  vi.mocked(saveGuide).mockRejectedValue(failure("23514", { message: "RR-117: el guía está adscrito a una ruta de Distrito Capital, Libertador, que no es una de sus zonas." }));
  expect((await saveGuideAction(INITIAL_FORM_STATE, guideForm({}))).fieldErrors.municipio)
    .toBe("Está adscrito a una ruta en un municipio que quitaste de su zona. Quita antes la adscripción en Rutas fijas.");
  vi.mocked(saveGuide).mockRejectedValue(failure("23503", {}));
  expect((await saveGuideAction(INITIAL_FORM_STATE, guideForm({}))).fieldErrors.municipio).toBe("Un municipio elegido ya no existe. Vuelve a cargar la página.");
  vi.mocked(saveGuide).mockRejectedValue(failure("P0002", {}));
  const gone = await saveGuideAction(INITIAL_FORM_STATE, guideForm({ guia_rtn: "0187-2214", guia_licencia: "LIC-DC-5530" }));
  expect(gone.message).toBe("El guía ya no existe. Vuelve a la lista.");
  expect(redirect).not.toHaveBeenCalled();
}
it("explica la combinación repetida, la zona de sus rutas y el guía que ya no existe", rejected);

async function deleted(): Promise<void> {
  const data = form({ guia: encodeGuideKey(KEY) });
  expect((await deleteGuideAction(INITIAL_FORM_STATE, data)).message).toBe("Se eliminó el guía RTN 0187-2214 con su cuenta.");
  expect(deleteGuide).toHaveBeenCalledWith(session, KEY);
  vi.mocked(deleteGuide).mockRejectedValue(failure("23001", { constraint: "fk_contrata_guia_guia" }));
  expect((await deleteGuideAction(INITIAL_FORM_STATE, data)).message).toBe("El guía RTN 0187-2214 no se elimina porque tiene contrataciones. Su historial se conserva.");
  vi.mocked(deleteGuide).mockRejectedValue(failure("23503", { constraint: "fk_sirve_guia" }));
  expect((await deleteGuideAction(INITIAL_FORM_STATE, data)).message).toBe("El guía RTN 0187-2214 no se elimina porque tiene rutas adscritas. Su historial se conserva.");
  expect((await deleteGuideAction(INITIAL_FORM_STATE, form({ guia: "x" }))).message).toBe("No se reconoce el guía.");
}
it("elimina el guía o explica qué lo conserva", deleted);
