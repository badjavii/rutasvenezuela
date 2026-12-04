/**
 * @file pool.ts
 * @brief Pool de conexiones PostgreSQL de la aplicación.
 */
import "server-only";
import { Pool } from "pg";

// Pool de conexiones de la aplicación. DATABASE_URL conecta siempre como app_rv
// (ver .env.example); nunca como postgres ni rv_owner. No usar pool.query para una
// secuencia transaccional: eso lo hace runAsActor con una sola conexión.
let pool: Pool | null = null;

/**
 * Obtiene el pool utilizado por la capa de aplicación.
 */
export function getPool(): Pool {
  if (pool !== null) {
    return pool;
  }
  const connectionString = process.env.DATABASE_URL;
  if (connectionString === undefined || connectionString === "") {
    throw new Error("Falta DATABASE_URL: la conexión de app_rv a PostgreSQL.");
  }
  pool = new Pool({ connectionString: connectionString });
  return pool;
}
