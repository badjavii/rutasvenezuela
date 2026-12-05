/**
 * @file authentication.ts
 * @brief Transacción técnica sin identidad de actor para el login futuro.
 * @security No valida credenciales ni emite sesiones; solo fija un rol constante.
 */
import "server-only";
import { getAuthenticationPool } from "./pool";
import { auditTransaction } from "./audit";
import type { ActorOperation, ClientSource } from "./actor";

export async function runAsAuthentication<Result>(source:ClientSource,operation:ActorOperation<Result>):Promise<Result> {
  const client=await source.connect();
  try {
    await client.query("BEGIN");
    await client.query("SET LOCAL ROLE rol_autenticacion");
    await client.query("SELECT set_config('app.id_cuenta', '', true)");
    const result=await operation(client);
    await client.query("COMMIT");
    client.release(false);
    return result;
  } catch(error) {
    let destroy=false;
    try { await client.query("ROLLBACK"); }
    catch { destroy=true; }
    client.release(destroy);
    throw error;
  }
}

export async function withAuthentication<Result>(operation:ActorOperation<Result>):Promise<Result> {
  async function execute(observed:ActorOperation<Result>):Promise<Result> {
    return runAsAuthentication(getAuthenticationPool(),observed);
  }
  return auditTransaction("authentication",null,execute,operation);
}
