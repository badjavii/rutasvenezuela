import { afterAll, beforeAll, describe, expect, it, vi } from "vitest";
import { closePools, getPool, getAuthenticationPool } from "./pool";
import { withActor } from "./actor";
import { withAuthentication } from "./authentication";
import type { DatabaseClient } from "./actor";

async function readIdentity(client: DatabaseClient): Promise<Record<string, unknown>> {
  const result=await client.query("SELECT session_user AS login,current_user AS role,NULLIF(current_setting('app.id_cuenta',true),'') AS account");
  return result.rows[0];
}

function configure(): void {
  const mapping = {
    DATABASE_URL: process.env.RV_TEST_DATABASE_URL,
    RV_ADMIN_DATABASE_URL: process.env.RV_TEST_ADMIN_DATABASE_URL,
    RV_AUTH_DATABASE_URL: process.env.RV_TEST_AUTH_DATABASE_URL,
  };
  for (const [name,value] of Object.entries(mapping)) {
    if (!value) throw new Error("Falta URL de prueba para "+name);
    vi.stubEnv(name,value);
  }
}

async function cleanup(): Promise<void> {
  await closePools();
  vi.unstubAllEnvs();
}

async function routing(): Promise<void> {
  expect(await withActor({accountId:12,role:"rol_visitante"},readIdentity)).toEqual({login:"app_rv",role:"rol_visitante",account:"12"});
  expect(await withActor({accountId:33,role:"rol_administrador"},readIdentity)).toEqual({login:"app_rv_admin",role:"rol_administrador",account:"33"});
  expect(await withAuthentication(readIdentity)).toEqual({login:"app_rv_auth",role:"rol_autenticacion",account:null});
  for (const pool of [getPool("rol_visitante"),getPool("rol_administrador"),getAuthenticationPool()]) {
    const {rows}=await pool.query("SELECT current_user=session_user AS reset,NULLIF(current_setting('app.id_cuenta',true),'') AS account");
    expect(rows[0]).toEqual({reset:true,account:null});
  }
}

async function rejectsCrossRole(): Promise<void> {
  await expect(getPool("rol_visitante").query("SET ROLE rol_administrador")).rejects.toMatchObject({code:"42501"});
  await expect(getPool("rol_administrador").query("SET ROLE rol_visitante")).rejects.toMatchObject({code:"42501"});
  await expect(getAuthenticationPool().query("SET ROLE rol_visitante")).rejects.toMatchObject({code:"42501"});
}

function suite():void {
  beforeAll(configure);
  afterAll(cleanup);
  it("usa login y rol esperados y limpia contexto",routing);
  it("impide asumir roles de otra cuenta",rejectsCrossRole);
}
describe("Aislamiento de los tres pools en PostgreSQL",suite);
