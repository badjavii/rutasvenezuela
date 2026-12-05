/**
 * @file nearby-resources.test.ts
 * @author Javier Otero
 * @brief Contrato unitario del repositorio de HU-02.
 */
import { expect, it, vi } from "vitest";
import type { QueryResult } from "pg";
import type { ActorOperation, DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import { nearbyResources } from "./spatial";
vi.mock("../db/actor");

async function nearbyContract(): Promise<void> {
  const session: Session={accountId:42,role:"rol_visitante"};
  async function query(text:string, values?:unknown[]):Promise<QueryResult> {
    expect(text).toBe("SELECT rutasvzla.fn_recursos_3d_cercanos($1, $2, $3) AS result");
    expect(values).toEqual([10.5,-66.9,900]);
    return {command:"SELECT",rowCount:1,oid:0,fields:[],rows:[{result:[]}]};
  }
  function release():void {}
  const client:DatabaseClient={query:query,release:release};
  async function execute<Result>(received:Session,operation:ActorOperation<Result>):Promise<Result> {
    expect(received).toEqual(session);
    return operation(client);
  }
  vi.mocked(withActor).mockImplementation(execute);
  expect(await nearbyResources(session,{latitude:10.5,longitude:-66.9,elevation:900})).toEqual([]);
}
it("invoca únicamente la función parametrizada y conserva la colección vacía", nearbyContract);
