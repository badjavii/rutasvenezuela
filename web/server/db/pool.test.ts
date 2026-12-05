import { afterEach, describe, expect, it, vi } from "vitest";
import { closePools, getPool, getAuthenticationPool } from "./pool";
import { runAsActor } from "./actor";
import type { ActorRole } from "./session";

const urls = {
  DATABASE_URL: "postgresql://app_rv:fixture@localhost:5432/rv",
  RV_ADMIN_DATABASE_URL: "postgresql://app_rv_admin:fixture@localhost:5432/rv",
  RV_AUTH_DATABASE_URL: "postgresql://app_rv_auth:fixture@localhost:5432/rv",
};

function configure(): void {
  for (const [name, value] of Object.entries(urls)) vi.stubEnv(name, value);
}

async function reset(): Promise<void> {
  await closePools();
  vi.unstubAllEnvs();
}

function separatesPools(): void {
  configure();
  const functional = getPool("rol_visitante");
  expect(getPool("rol_funcionario")).toBe(functional);
  expect(getPool("rol_administrador")).not.toBe(functional);
  expect(getAuthenticationPool()).not.toBe(functional);
  expect(getAuthenticationPool()).not.toBe(getPool("rol_administrador"));
}

function rejectsMissingAndWrongCredentials(): void {
  configure();
  vi.stubEnv("RV_ADMIN_DATABASE_URL", "");
  expect(function admin(): void { getPool("rol_administrador"); }).toThrow("RV_ADMIN_DATABASE_URL");
  vi.stubEnv("RV_ADMIN_DATABASE_URL", urls.DATABASE_URL);
  expect(function wrong(): void { getPool("rol_administrador"); }).toThrow("RV_ADMIN_DATABASE_URL");
  vi.stubEnv("RV_AUTH_DATABASE_URL", urls.RV_AUTH_DATABASE_URL+"?user=postgres");
  expect(getAuthenticationPool).toThrow("RV_AUTH_DATABASE_URL");
}

function rejectsUnknownRole(): void {
  configure();
  expect(function invalid(): void { getPool("postgres" as ActorRole); }).toThrow();
}

async function rejectsInvalidRuntimeRoleBeforeConnect(): Promise<void> {
  const connect = vi.fn();
  async function operation(): Promise<void> {}
  await expect(runAsActor({connect:connect},{accountId:1,role:"postgres" as ActorRole},operation)).rejects.toThrow();
  expect(connect).not.toHaveBeenCalled();
}

describe("Pools por cuenta técnica", function suite(): void {
  afterEach(reset);
  it("mantiene tres pools separados y reutiliza el funcional", separatesPools);
  it("no recurre a otra cuenta si faltan credenciales o son incorrectas", rejectsMissingAndWrongCredentials);
  it("rechaza roles fuera de la lista blanca", rejectsUnknownRole);
  it("rechaza un rol inválido antes de conectar", rejectsInvalidRuntimeRoleBeforeConnect);
});
