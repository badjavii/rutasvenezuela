/**
 * @file pool.ts
 * @brief Pools independientes por cuenta técnica, sin fallback.
 */
import "server-only";
import { Pool } from "pg";
import { parseSession } from "./session";
import type { ActorRole } from "./session";

type PoolKind = "functional" | "admin" | "auth";
const pools: Partial<Record<PoolKind, Pool>> = {};

const settings = {
  functional: { variable:"DATABASE_URL", login:"app_rv", max:5 },
  admin: { variable:"RV_ADMIN_DATABASE_URL", login:"app_rv_admin", max:2 },
  auth: { variable:"RV_AUTH_DATABASE_URL", login:"app_rv_auth", max:2 },
} as const;

function connectionString(kind:PoolKind):string {
  const config=settings[kind];
  const value=process.env[config.variable];
  if (!value) throw new Error("Falta "+config.variable);
  let url:URL;
  try {
    url=new URL(value);
    if ((url.protocol!=="postgresql:" && url.protocol!=="postgres:") ||
        decodeURIComponent(url.username)!==config.login ||
        !url.hostname || !url.password ||
        url.searchParams.has("user") || url.searchParams.has("password") ||
        url.searchParams.has("options")) throw new Error();
  } catch {
    throw new Error("Configuración inválida de "+config.variable+": se requiere "+config.login);
  }
  return value;
}

function poolFor(kind:PoolKind):Pool {
  const existing=pools[kind];
  if (existing!==undefined) return existing;
  const config=settings[kind];
  const pool=new Pool({connectionString:connectionString(kind),max:config.max,
    connectionTimeoutMillis:5000,idleTimeoutMillis:30000});
  function idleConnectionError():void {
    console.error("Fallo de conexión inactiva PostgreSQL ("+kind+")");
  }
  pool.on("error",idleConnectionError);
  pools[kind]=pool;
  return pool;
}

/** Selecciona el pool solo a partir de un rol de actor validado. */
export function getPool(role:ActorRole):Pool {
  if (parseSession({accountId:1,role:role})===null) throw new Error("Rol inválido");
  if (role==="rol_administrador") return poolFor("admin");
  return poolFor("functional");
}

/** Uso exclusivo del flujo de autenticación de servidor. */
export function getAuthenticationPool():Pool {
  return poolFor("auth");
}

/** Cierre explícito para pruebas o apagado controlado. */
export async function closePools():Promise<void> {
  const active:Pool[]=[];
  for (const kind of ["functional","admin","auth"] as const) {
    const pool=pools[kind];
    if (pool!==undefined) active.push(pool);
    delete pools[kind];
  }
  for (const pool of active) await pool.end();
}
