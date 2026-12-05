/**
 * @file auth.test.ts
 * @author Sebastián Armas
 * @brief Acciones de entrar y salir (V01, HU-08).
 */
import { beforeEach, expect, it, vi } from "vitest";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { closeSession, openSession } from "../db/authentication";
import { readSessionToken, signSessionToken } from "../auth/session-token";
import { signIn, signOut } from "./auth";
import { INITIAL_SIGN_IN } from "@/lib/sign-in";
vi.mock("next/headers");
vi.mock("next/navigation");
vi.mock("../db/authentication");

const SECRET = "una-clave-de-prueba-de-al-menos-32-caracteres";
const SID = "0b6f5d2e-8f43-4c1a-9e57-3c1f1d2a7b10";
const jar = { set: vi.fn(), get: vi.fn(), delete: vi.fn() };

function redirected(path: string): never {
  throw new Error("REDIRECT " + path);
}

async function jarPromise(): Promise<Awaited<ReturnType<typeof cookies>>> {
  return jar as unknown as Awaited<ReturnType<typeof cookies>>;
}

function reset(): void {
  vi.stubEnv("RV_SESSION_SECRET", SECRET);
  jar.set.mockReset();
  jar.get.mockReset();
  jar.delete.mockReset();
  vi.mocked(cookies).mockImplementation(jarPromise);
  vi.mocked(redirect).mockImplementation(redirected);
  vi.mocked(openSession).mockReset();
  vi.mocked(closeSession).mockReset();
}
beforeEach(reset);

function form(values: Record<string, string>): FormData {
  const data = new FormData();
  for (const [key, value] of Object.entries(values)) {
    data.set(key, value);
  }
  return data;
}

async function success(): Promise<void> {
  vi.mocked(openSession).mockResolvedValue({ sessionId: SID, accountId: 7, role: "rol_visitante", expiresAt: new Date(Date.now() + 1800000) });
  await expect(signIn(INITIAL_SIGN_IN, form({ tipo: "visitante", identificador: " V-1 ", contrasena: "clave" }))).rejects.toThrow("REDIRECT /explorar");
  expect(vi.mocked(openSession).mock.calls[0].slice(1)).toEqual(["visitante", "V-1", "clave", null]);
  const [name, token, options] = jar.set.mock.calls[0];
  expect(name).toBe("rv_sesion");
  expect(readSessionToken(token, SECRET, Math.floor(Date.now() / 1000))).toMatchObject({ sid: SID, accountId: 7, role: "rol_visitante" });
  expect(options).toMatchObject({ httpOnly: true, sameSite: "lax", path: "/", maxAge: 1800 });
}
it("abre la sesión, guarda la cookie firmada y lleva al inicio del rol", success);

async function opensGuideSession(): Promise<void> {
  vi.mocked(openSession).mockResolvedValue({ sessionId: SID, accountId: 18, role: "rol_guia", expiresAt: new Date(Date.now() + 1800000) });
  const credentials = form({ tipo: "guia", identificador: "RTN-9", licencia: "LIC-2", contrasena: "clave" });
  await expect(signIn(INITIAL_SIGN_IN, credentials)).rejects.toThrow("REDIRECT /credenciales/validar");
  expect(vi.mocked(openSession).mock.calls[0].slice(1)).toEqual(["guia", "RTN-9", "clave", "LIC-2"]);
  const [name, token] = jar.set.mock.calls[0];
  expect(name).toBe("rv_sesion");
  expect(readSessionToken(token, SECRET, Math.floor(Date.now() / 1000))).toMatchObject({ sid: SID, accountId: 18, role: "rol_guia" });
}
it("abre la sesión de la licencia confirmada por el gestor y lleva al guía a validar credenciales", opensGuideSession);

async function rejected(): Promise<void> {
  vi.mocked(openSession).mockResolvedValue(null);
  const state = await signIn(INITIAL_SIGN_IN, form({ tipo: "guia", identificador: "RTN-9", licencia: " LIC-2 ", contrasena: "mala" }));
  expect(vi.mocked(openSession).mock.calls[0].slice(1)).toEqual(["guia", "RTN-9", "mala", "LIC-2"]);
  expect(state).toEqual({ error: "Los datos de acceso no coinciden. Revísalos e inténtalo de nuevo.", type: "guia", identifier: "RTN-9" });
  expect(jar.set).not.toHaveBeenCalled();
}
it("rechaza sin decir qué falló y sin devolver la contraseña", rejected);

async function missingLicense(): Promise<void> {
  const state = await signIn(INITIAL_SIGN_IN, form({ tipo: "guia", identificador: "RTN-9", contrasena: "clave" }));
  expect(state.error).toBeTruthy();
  expect(openSession).not.toHaveBeenCalled();
  expect(jar.set).not.toHaveBeenCalled();
}
it("exige la licencia para abrir una sesión de guía", missingLicense);

async function invalidType(): Promise<void> {
  const state = await signIn(INITIAL_SIGN_IN, form({ tipo: "rol_administrador", identificador: "A-1", contrasena: "x" }));
  expect(state.error).not.toBeNull();
  expect(openSession).not.toHaveBeenCalled();
}
it("no acepta un tipo que no es de V01", invalidType);

async function limited(): Promise<void> {
  vi.mocked(openSession).mockResolvedValue(null);
  for (let n = 0; n < 5; n++) {
    await signIn(INITIAL_SIGN_IN, form({ tipo: "comercio", identificador: "J-LIMITE", contrasena: "mala" }));
  }
  vi.mocked(openSession).mockClear();
  const state = await signIn(INITIAL_SIGN_IN, form({ tipo: "comercio", identificador: "J-LIMITE", contrasena: "buena" }));
  expect(state.error).toContain("Demasiados intentos");
  expect(openSession).not.toHaveBeenCalled();
}
it("tras cinco fallos deja de consultar el gestor", limited);

async function signsOut(): Promise<void> {
  const now = Math.floor(Date.now() / 1000);
  jar.get.mockReturnValue({ name: "rv_sesion", value: signSessionToken({ sid: SID, accountId: 7, role: "rol_visitante", iat: now, exp: now + 1800 }, SECRET) });
  await expect(signOut()).rejects.toThrow("REDIRECT /entrar");
  expect(vi.mocked(closeSession).mock.calls[0][1]).toBe(SID);
  expect(jar.delete).toHaveBeenCalledWith("rv_sesion");
}
it("cerrar sesión revoca esta sesión en el gestor y borra la cookie", signsOut);

async function signsOutForged(): Promise<void> {
  jar.get.mockReturnValue({ name: "rv_sesion", value: "falsa.firma" });
  await expect(signOut()).rejects.toThrow("REDIRECT /entrar");
  expect(closeSession).not.toHaveBeenCalled();
  expect(jar.delete).toHaveBeenCalledWith("rv_sesion");
}
it("una cookie alterada solo se borra", signsOutForged);
