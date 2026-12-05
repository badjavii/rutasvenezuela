/**
 * @file verified-session.test.ts
 * @author Javier Otero, Sebastián Armas
 * @brief Falla cerrado: sin cookie válida y vigente en el gestor no hay sesión.
 */
import { beforeEach, expect, it, vi } from "vitest";
import { cookies } from "next/headers";
import { signSessionToken } from "../auth/session-token";
import { checkSession } from "./authentication";
import { getVerifiedSession } from "./verified-session";
vi.mock("next/headers");
vi.mock("./authentication");
vi.mock("./pool");

const SECRET = "una-clave-de-prueba-de-al-menos-32-caracteres";
const SID = "0b6f5d2e-8f43-4c1a-9e57-3c1f1d2a7b10";
let cookie: string | undefined;

function jar(): Awaited<ReturnType<typeof cookies>> {
  function get(name: string): { name: string; value: string } | undefined {
    if (name !== "rv_sesion" || cookie === undefined) {
      return undefined;
    }
    return { name: name, value: cookie };
  }
  return { get: get } as unknown as Awaited<ReturnType<typeof cookies>>;
}

async function jarPromise(): Promise<Awaited<ReturnType<typeof cookies>>> {
  return jar();
}

function reset(): void {
  cookie = undefined;
  vi.stubEnv("RV_SESSION_SECRET", SECRET);
  vi.mocked(cookies).mockImplementation(jarPromise);
  vi.mocked(checkSession).mockReset();
}
beforeEach(reset);

function token(role: "rol_visitante" | "rol_guia"): string {
  const now = Math.floor(Date.now() / 1000);
  return signSessionToken({ sid: SID, accountId: 7, role: role, iat: now, exp: now + 1800 }, SECRET);
}

async function closed(): Promise<void> {
  expect(await getVerifiedSession()).toBeNull();
  expect(checkSession).not.toHaveBeenCalled();
}
it("sin cookie no existe sesión válida", closed);

async function forged(): Promise<void> {
  cookie = token("rol_visitante") + "x";
  expect(await getVerifiedSession()).toBeNull();
  expect(checkSession).not.toHaveBeenCalled();
}
it("una cookie alterada no llega al gestor", forged);

async function valid(): Promise<void> {
  cookie = token("rol_visitante");
  vi.mocked(checkSession).mockResolvedValue({ accountId: 7, role: "rol_visitante" });
  expect(await getVerifiedSession()).toEqual({ accountId: 7, role: "rol_visitante" });
  expect(vi.mocked(checkSession).mock.calls[0][1]).toBe(SID);
}
it("devuelve la sesión que el gestor confirma", valid);

async function revoked(): Promise<void> {
  cookie = token("rol_visitante");
  vi.mocked(checkSession).mockResolvedValue(null);
  expect(await getVerifiedSession()).toBeNull();
}
it("una sesión cerrada en otro momento ya no vale", revoked);

async function mismatch(): Promise<void> {
  cookie = token("rol_visitante");
  vi.mocked(checkSession).mockResolvedValue({ accountId: 7, role: "rol_guia" });
  expect(await getVerifiedSession()).toBeNull();
}
it("rechaza si la cookie y el gestor no coinciden", mismatch);

async function noSecret(): Promise<void> {
  cookie = token("rol_visitante");
  vi.stubEnv("RV_SESSION_SECRET", "");
  expect(await getVerifiedSession()).toBeNull();
}
it("sin clave de firma configurada falla cerrado", noSecret);
