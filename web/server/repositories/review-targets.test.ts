/**
 * @file review-targets.test.ts
 * @author Javier Otero
 * @brief Contrato unitario de lectura de objetivos de HU-22.
 */
import { expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import { listReviewTargets } from "./evaluations";
vi.mock("../db/actor");

async function contract(): Promise<void> {
  const session:Session={accountId:42,role:"rol_visitante"};
  async function query(statement:string,values?:unknown[]):Promise<QueryResult> {
    expect(statement).toBe("SELECT rutasvzla.fn_consultar_objetivos_evaluacion() AS result");
    expect(values).toEqual([]);
    return {command:"SELECT",rowCount:1,oid:0,fields:[],rows:[{result:[]}]};
  }
  function release():void {}
  const client:DatabaseClient={query:query,release:release};
  async function execute<Result>(received:Session,operation:ActorOperation<Result>):Promise<Result> {
    expect(received).toEqual(session);
    return operation(client);
  }
  vi.mocked(withActor).mockImplementation(execute);
  expect(await listReviewTargets(session)).toEqual([]);
}
it("invoca solo la rutina con el contexto del visitante",contract);
