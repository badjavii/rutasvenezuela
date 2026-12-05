import { afterEach, expect, it, vi } from "vitest";
import { auditTransaction, recordAudit, withAuditScope } from "./audit";
import type { ActorOperation, DatabaseClient } from "./actor";
import type { QueryResult } from "pg";

const session={accountId:19,role:"rol_administrador"} as const;
function ignore():void {}
function capture() {return vi.spyOn(console,"info").mockImplementation(ignore);}
function reset():void {vi.restoreAllMocks();}
afterEach(reset);

async function scopeIsolation():Promise<void> {
  const log=capture();
  async function first():Promise<void> {
    recordAudit("action","saveInstitution",session,"succeeded");
    await Promise.resolve();
    recordAudit("database","sp_registrar_ente",session,"committed");
  }
  async function second():Promise<void> {
    recordAudit("action","saveTerritory",null,"denied");
  }
  await Promise.all([withAuditScope(first),withAuditScope(second)]);
  function parse(call:unknown[]){return JSON.parse(String(call[0]));}
  const rows=log.mock.calls.map(parse);
  expect(rows[0].requestId).toBe(rows[2].requestId);
  expect(rows[0].requestId).not.toBe(rows[1].requestId);
  expect(rows[1].accountId).toBeNull();
  expect(rows[0].accountId).toBe(19);
}

async function transactionResult():Promise<void> {
  const log=capture();
  let fail=false;
  async function query():Promise<QueryResult> {
    if(fail) throw new Error("SECRET_PASSWORD and private SQL details");
    return {command:"CALL",rowCount:0,oid:0,fields:[],rows:[]};
  }
  function release():void {}
  const client:DatabaseClient={query:query,release:release};
  async function run(operation:ActorOperation<void>):Promise<void> {await operation(client);}
  async function operation(db:DatabaseClient):Promise<void> {
    await db.query("CALL rutasvzla.sp_registrar_ente($1,$2)",["RIF-PRIVATE","SECRET_PASSWORD"]);
  }
  await auditTransaction("database",session,run,operation);
  fail=true;
  await expect(auditTransaction("database",session,run,operation)).rejects.toThrow();
  function line(call:unknown[]):string {return String(call[0]);}
  const logs=log.mock.calls.map(line);
  expect(logs.join(" ")).not.toMatch(/SECRET_PASSWORD|RIF-PRIVATE|private SQL|\$1/);
  expect(JSON.parse(logs[0])).toMatchObject({operation:"sp_registrar_ente",outcome:"committed",accountId:19});
  expect(JSON.parse(logs[1])).toMatchObject({operation:"sp_registrar_ente",outcome:"failed",accountId:19});
}

function auditSinkFailure():void {
  function broken(){throw new Error("sink unavailable");}
  function write(){recordAudit("action","saveTerritory",session,"succeeded");}
  vi.spyOn(console,"info").mockImplementation(broken);
  expect(write).not.toThrow();
}

it("correlaciona eventos de una solicitud sin mezclar solicitudes simultáneas",scopeIsolation);
it("registra resultado transaccional sin valores ni detalles de error",transactionResult);
it("no altera el resultado de negocio si falla la salida de auditoría",auditSinkFailure);
