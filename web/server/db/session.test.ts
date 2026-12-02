// Validación de la sesión antes de abrir una conexión (contrato de seguridad,
// secciones 2 y 3): el rol sale de una lista blanca del servidor y la cuenta es un
// entero válido. Casos SEC-06 y SEC-10 en la capa de aplicación.
import { describe, expect, it } from "vitest";
import { parseSession } from "./session";

function acceptsEveryActorRole(): void {
  const roles = ["rol_visitante", "rol_guia", "rol_comercio", "rol_ente", "rol_funcionario", "rol_administrador"];
  for (const role of roles) {
    expect(parseSession({ accountId: 42, role: role })).toEqual({ accountId: 42, role: role });
  }
}

function rejectsRolesOutsideTheWhitelist(): void {
  const roles = ["rv_owner", "postgres", "app_rv", "rol_autenticacion", "ROL_VISITANTE", "rol_visitante; DROP SCHEMA rutasvzla", ""];
  for (const role of roles) {
    expect(parseSession({ accountId: 42, role: role })).toBeNull();
  }
}

function rejectsInvalidAccounts(): void {
  const accounts = [0, -1, 1.5, 2147483648, Number.NaN, "42", null];
  for (const accountId of accounts) {
    expect(parseSession({ accountId: accountId, role: "rol_visitante" })).toBeNull();
  }
}

function rejectsValuesThatAreNotASession(): void {
  const values = [null, undefined, "rol_visitante", 42, [], { role: "rol_visitante" }, { accountId: 42 }];
  for (const value of values) {
    expect(parseSession(value)).toBeNull();
  }
}

function describeParseSession(): void {
  it("acepta los seis roles de actor", acceptsEveryActorRole);
  it("rechaza roles fuera de la lista blanca", rejectsRolesOutsideTheWhitelist);
  it("rechaza cuentas que no son enteros positivos de PostgreSQL", rejectsInvalidAccounts);
  it("rechaza valores que no son una sesión", rejectsValuesThatAreNotASession);
}

describe("parseSession", describeParseSession);
