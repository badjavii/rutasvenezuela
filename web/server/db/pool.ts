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

/**
 * @brief Valida la URL de una cuenta técnica para el entorno seleccionado.
 * @param kind Frontera funcional, administrativa o de autenticación.
 * @param target Entorno local o Supabase, fijado al arrancar el proceso.
 * @throws Error Si la cuenta, host, proyecto o puerto no corresponden al contrato.
 * @security Nunca incorpora la URL ni su contraseña al mensaje de error.
 */
function connectionString(kind:PoolKind,target:string):string {
  const config=settings[kind];
  const value=process.env[config.variable];
  if (!value) throw new Error("Falta "+config.variable);
  let url:URL;
  try {
    url=new URL(value);
    if ((url.protocol!=="postgresql:" && url.protocol!=="postgres:") ||
        !url.hostname || !url.password || !url.pathname || url.pathname==="/" ||
        url.search || url.hash) throw new Error();
    const login=decodeURIComponent(url.username);
    if (target==="local") {
      if (login!==config.login || !["localhost","127.0.0.1","[::1]","db"].includes(url.hostname)) throw new Error();
    } else if (target==="supabase") {
      const project=process.env.RV_SUPABASE_PROJECT_REF;
      if (!project || !/^[a-z0-9]{20}$/.test(project) ||
          (url.port!=="" && url.port!=="5432") || url.pathname!=="/postgres") throw new Error();
      const direct=url.hostname==="db."+project+".supabase.co" && login===config.login;
      const sessionPooler=/^aws-[0-9]+-[a-z0-9-]+\.pooler\.supabase\.com$/.test(url.hostname) &&
        login===config.login+"."+project;
      if (!direct && !sessionPooler) throw new Error();
    } else throw new Error();
  } catch {
    throw new Error("Configuración inválida de "+config.variable+": se requiere "+config.login);
  }
  return value;
}

/**
 * @brief Selecciona exclusivamente las credenciales del entorno activo.
 * @security Las tres conexiones remotas deben corresponder al mismo endpoint.
 * TLS verifica certificado y hostname; nunca se permite sslmode=disable.
 */
function poolFor(kind:PoolKind):Pool {
  const existing=pools[kind];
  if (existing!==undefined) return existing;
  const config=settings[kind];
  const target=process.env.RV_DB_TARGET ?? "local";
  const connection=connectionString(kind,target);
  if (target==="supabase") {
    const endpoint=new URL(connection);
    for (const other of ["functional","admin","auth"] as const) {
      const candidate=new URL(connectionString(other,target));
      if (candidate.host!==endpoint.host || candidate.pathname!==endpoint.pathname) {
        throw new Error("Las tres cuentas deben usar el mismo endpoint Supabase.");
      }
    }
  }
  const options:ConstructorParameters<typeof Pool>[0]={
    connectionString:connection,max:config.max,
    connectionTimeoutMillis:5000,idleTimeoutMillis:30000
  };
  if (target==="supabase") {
    const ca=process.env.RV_DB_CA_PEM;
    if (!ca || !ca.includes("BEGIN CERTIFICATE")) throw new Error("Falta RV_DB_CA_PEM (certificado de Supabase).");
    options.ssl={rejectUnauthorized:true,ca:ca.replace(/\\n/g,"\n")};
  }
  const pool=new Pool(options);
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
