"use server";
/**
 * @file nearby.ts
 * @author Javier Otero
 * @brief Consulta real de HU-02. La ubicación se envía solo al solicitar búsqueda.
 */
import type {NearbyState} from "@/lib/nearby-state";
import {getVerifiedSession} from "../db/verified-session";
import {recordAudit,withAuditScope} from "../db/audit";
import type {Session} from "../db/session";
import {loadNearbyAnchors} from "../nearby-anchors";
import {field,numeric} from "./action-context";

/** @brief Valida la sesión del visitante antes de recuperar anclajes del gestor. */
export async function lookupNearby(previous:NearbyState,data:FormData):Promise<NearbyState> {
  async function execute():Promise<NearbyState> {
  let session:Session|null=null;
  let revision=1;
  if(Number.isSafeInteger(previous.revision) && previous.revision>=0 && previous.revision<Number.MAX_SAFE_INTEGER) revision=previous.revision+1;
  try {
    session=await getVerifiedSession();
    if(session===null || session.role!=="rol_visitante") {
      recordAudit("action","lookupNearby",session,"denied");
      return {status:"error",message:"No hay una sesión autorizada.",anchors:[],revision:revision};
    }
    const latitude=numeric(field(data,"latitude",50),"latitude");
    const longitude=numeric(field(data,"longitude",50),"longitude");
    const elevation=numeric(field(data,"elevation",50),"elevation");
    const anchors=await loadNearbyAnchors(session,{latitude:latitude,longitude:longitude,elevation:elevation});
    recordAudit("action","lookupNearby",session,"succeeded");
    return {status:"ok",message:"",anchors:anchors,revision:revision};
  } catch {
    recordAudit("action","lookupNearby",session,"failed");
    return {status:"error",message:"No se pudo obtener los recursos. Comprueba las coordenadas y la sesión.",anchors:[],revision:revision};
  }
  }
  return withAuditScope(execute);
}
