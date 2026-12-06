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
  vi.stubEnv("RV_DB_TARGET", "local");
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
  function admin():void { getPool("rol_administrador"); }
  expect(admin).toThrow("RV_ADMIN_DATABASE_URL");
  vi.stubEnv("RV_ADMIN_DATABASE_URL", urls.DATABASE_URL);
  expect(admin).toThrow("RV_ADMIN_DATABASE_URL");
  vi.stubEnv("RV_AUTH_DATABASE_URL", urls.RV_AUTH_DATABASE_URL+"?user=postgres");
  expect(getAuthenticationPool).toThrow("RV_AUTH_DATABASE_URL");
}

function rejectsUnknownRole(): void {
  configure();
  function invalid():void { getPool("postgres" as ActorRole); }
  expect(invalid).toThrow();
}

async function rejectsInvalidRuntimeRoleBeforeConnect(): Promise<void> {
  const connect = vi.fn();
  async function operation(): Promise<void> {}
  await expect(runAsActor({connect:connect},{accountId:1,role:"postgres" as ActorRole},operation)).rejects.toThrow();
  expect(connect).not.toHaveBeenCalled();
}

function configureRemote():void {
  vi.stubEnv("RV_DB_TARGET","supabase");
  vi.stubEnv("RV_DB_CA_PEM","-----BEGIN CERTIFICATE-----\\nfixture\\n-----END CERTIFICATE-----");
  vi.stubEnv("RV_SUPABASE_PROJECT_REF","abcdefghijklmnopqrst");
  const host="aws-0-sa-east-1.pooler.supabase.com:5432/postgres";
  vi.stubEnv("DATABASE_URL","postgresql://app_rv.abcdefghijklmnopqrst:fixture@"+host);
  vi.stubEnv("RV_ADMIN_DATABASE_URL","postgresql://app_rv_admin.abcdefghijklmnopqrst:fixture@"+host);
  vi.stubEnv("RV_AUTH_DATABASE_URL","postgresql://app_rv_auth.abcdefghijklmnopqrst:fixture@"+host);
}

function acceptsRemotePooler():void {
  configureRemote();
  expect(getPool("rol_visitante")).not.toBe(getAuthenticationPool());
  expect(getPool("rol_administrador")).not.toBe(getAuthenticationPool());
}

function acceptsDirectRemote():void {
  configureRemote();
  const host="db.abcdefghijklmnopqrst.supabase.co:5432/postgres";
  vi.stubEnv("DATABASE_URL","postgresql://app_rv:fixture@"+host);
  vi.stubEnv("RV_ADMIN_DATABASE_URL","postgresql://app_rv_admin:fixture@"+host);
  vi.stubEnv("RV_AUTH_DATABASE_URL","postgresql://app_rv_auth:fixture@"+host);
  expect(getAuthenticationPool()).not.toBe(getPool("rol_administrador"));
}

function requiresCertificate():void {
  configureRemote();
  vi.stubEnv("RV_DB_CA_PEM","");
  expect(getAuthenticationPool).toThrow("RV_DB_CA_PEM");
}

function rejectsMixedRemote():void {
  configureRemote();
  vi.stubEnv("RV_AUTH_DATABASE_URL",urls.RV_AUTH_DATABASE_URL);
  function functional():void { getPool("rol_visitante"); }
  expect(functional).toThrow("RV_AUTH_DATABASE_URL");
}

function rejectsUnsafeRemote():void {
  configureRemote();
  vi.stubEnv("DATABASE_URL","postgresql://app_rv.abcdefghijklmnopqrst:fixture@aws-0-sa-east-1.pooler.supabase.com:6543/postgres");
  function functional():void { getPool("rol_visitante"); }
  expect(functional).toThrow("DATABASE_URL");
  vi.stubEnv("DATABASE_URL","postgresql://app_rv.abcdefghijklmnopqrst:fixture@aws-0-sa-east-1.pooler.supabase.com:5432/postgres?sslmode=disable");
  expect(functional).toThrow("DATABASE_URL");
  vi.stubEnv("DATABASE_URL","postgresql://app_rv.otherproject:fixture@aws-0-sa-east-1.pooler.supabase.com:5432/postgres");
  expect(functional).toThrow("DATABASE_URL");
}

function suite():void {
  afterEach(reset);
  it("acepta las tres cuentas del session pooler remoto",acceptsRemotePooler);
  it("acepta conexión directa con cuentas técnicas sin sufijo",acceptsDirectRemote);
  it("exige el certificado CA remoto",requiresCertificate);
  it("rechaza mezclar bases local y remota",rejectsMixedRemote);
  it("rechaza puerto transaccional, TLS desactivado y proyecto incorrecto",rejectsUnsafeRemote);
  it("mantiene tres pools separados y reutiliza el funcional", separatesPools);
  it("no recurre a otra cuenta si faltan credenciales o son incorrectas", rejectsMissingAndWrongCredentials);
  it("rechaza roles fuera de la lista blanca", rejectsUnknownRole);
  it("rechaza un rol inválido antes de conectar", rejectsInvalidRuntimeRoleBeforeConnect);
}
describe("Pools por cuenta técnica",suite);
