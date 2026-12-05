/**
 * @file audit.ts
 * @brief Auditoría de aplicación correlacionada, sin contenido de negocio.
 * @security Los nombres de operación proceden de código del servidor; no se
 * registran parámetros, errores, filas, secretos ni datos de formularios.
 */
import "server-only";
import { AsyncLocalStorage } from "node:async_hooks";
import { randomUUID } from "node:crypto";
import { parseSession } from "./session";
import type { Session } from "./session";
import type { ActorOperation, DatabaseClient } from "./actor";

type Stage = "action" | "database" | "authentication";
type Outcome = "succeeded" | "denied" | "committed" | "failed";
const correlation = new AsyncLocalStorage<string>();

/** Reutiliza el identificador de la solicitud durante operaciones anidadas. */
export async function withAuditScope<Result>(operation:()=>Promise<Result>):Promise<Result> {
  if (correlation.getStore()!==undefined) return operation();
  return correlation.run(randomUUID(),operation);
}

/** Emite únicamente campos explícitos; nunca un objeto de error o de solicitud. */
export function recordAudit(stage:Stage,operation:string,session:Session|null,outcome:Outcome):void {
  const verified=parseSession(session);
  let name="unknown_operation";
  if (/^[a-zA-Z][a-zA-Z0-9_]{0,79}$/.test(operation)) name=operation;
  const event={
    event:"rv_security_audit",
    timestamp:new Date().toISOString(),
    requestId:correlation.getStore()??randomUUID(),
    stage:stage,
    operation:name,
    accountId:verified?.accountId??null,
    role:verified?.role??null,
    outcome:outcome,
  };
  try {
    console.info(JSON.stringify(event));
  } catch {
    // No informar un fallo de negocio después de una escritura ya confirmada.
    // El colector de logs y las alertas de pérdida son infraestructura pendiente.
  }
}

function routineName(statement:string):string|null {
  const match=/^\s*(?:CALL\s+|SELECT\s+(?:\*\s+FROM\s+|[a-z_][a-z0-9_]*(?:\s*,\s*[a-z_][a-z0-9_]*)*\s+FROM\s+)?)rutasvzla\.((?:sp|fn)_[a-z0-9_]{1,76})\s*\(/i.exec(statement);
  if (match===null) return null;
  return match[1].toLowerCase();
}

/** Registra rutinas intentadas tras terminar la transacción, incluso al fallar. */
export async function auditTransaction<Result>(
  stage:"database"|"authentication",
  session:Session|null,
  run:(operation:ActorOperation<Result>)=>Promise<Result>,
  operation:ActorOperation<Result>,
):Promise<Result> {
  async function scoped():Promise<Result> {
    const names=new Set<string>();
    async function observe(client:DatabaseClient):Promise<Result> {
      async function query(statement:string,values?:unknown[]) {
        const name=routineName(statement);
        if (name!==null && names.size<32) names.add(name);
        return client.query(statement,values);
      }
      function release(destroy?:boolean):void {client.release(destroy);}
      const observed:DatabaseClient={query:query,release:release};
      return operation(observed);
    }
    function emit(outcome:Outcome):void {
      if (names.size===0) recordAudit(stage,stage+"_transaction",session,outcome);
      else for (const name of names) recordAudit(stage,name,session,outcome);
    }
    try {
      const result=await run(observe);
      emit("committed");
      return result;
    } catch(error) {
      // "failed" no afirma rollback confirmado si la conexión o COMMIT falló.
      emit("failed");
      throw error;
    }
  }
  return withAuditScope(scoped);
}
