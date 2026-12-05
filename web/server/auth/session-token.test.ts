/**
 * @file session-token.test.ts
 * @author Sebastián Armas
 * @brief Cookie de sesión firmada: firma, vencimiento y forma (HU-08).
 */
import { expect, it } from "vitest";
import { readSessionToken, signSessionToken } from "./session-token";
import type { SessionClaims } from "./session-token";

const SECRET = "una-clave-de-prueba-de-al-menos-32-caracteres";
const CLAIMS: SessionClaims = { sid: "0b6f5d2e-8f43-4c1a-9e57-3c1f1d2a7b10", accountId: 7, role: "rol_visitante", iat: 1000, exp: 2800 };

function roundTrip(): void {
  expect(readSessionToken(signSessionToken(CLAIMS, SECRET), SECRET, 1500)).toEqual(CLAIMS);
}
it("lee la sesión que firmó el servidor", roundTrip);

function tampered(): void {
  const token = signSessionToken(CLAIMS, SECRET);
  const [, signature] = token.split(".");
  const forged = Buffer.from(JSON.stringify({ ...CLAIMS, role: "rol_administrador" })).toString("base64url") + "." + signature;
  expect(readSessionToken(forged, SECRET, 1500)).toBeNull();
}
it("rechaza un rol cambiado en la cookie", tampered);

function otherSecret(): void {
  expect(readSessionToken(signSessionToken(CLAIMS, SECRET), SECRET + "x", 1500)).toBeNull();
}
it("rechaza una firma hecha con otra clave", otherSecret);

function expired(): void {
  const token = signSessionToken(CLAIMS, SECRET);
  expect(readSessionToken(token, SECRET, 2800)).toBeNull();
  expect(readSessionToken(token, SECRET, 2799)).toEqual(CLAIMS);
}
it("rechaza la sesión al cumplir los 30 minutos", expired);

function malformed(): void {
  const bad = ["", "abc", "a.b.c", ".", "x." + "y".repeat(43)];
  for (const token of bad) {
    expect(readSessionToken(token, SECRET, 1500)).toBeNull();
  }
  const unknownRole = signSessionToken({ ...CLAIMS, role: "rol_autenticacion" } as unknown as SessionClaims, SECRET);
  expect(readSessionToken(unknownRole, SECRET, 1500)).toBeNull();
  const badId = signSessionToken({ ...CLAIMS, sid: "no-es-uuid" }, SECRET);
  expect(readSessionToken(badId, SECRET, 1500)).toBeNull();
}
it("rechaza cookies sin la forma esperada", malformed);

function shortSecret(): void {
  function sign(): string {
    return signSessionToken(CLAIMS, "corta");
  }
  expect(sign).toThrow();
}
it("no firma con una clave corta", shortSecret);
