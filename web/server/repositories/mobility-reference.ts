/**
 * @file mobility-reference.ts
 * @author Javier Otero
 * @brief Reutiliza las rutinas administrativas de Sebastián para el selector de tramo de V14.
 * @security No concede privilegios adicionales ni consulta tablas directamente.
 */
import "server-only";
import type {Session} from "../db/session";
import {readFunction,textField} from "./routine";
import {finiteField} from "@/lib/routine-fields";
import type {SegmentKey} from "./heritage";

/** @brief Recupera claves de tramos por municipio usando el contrato de movilidad. */
export async function listMunicipalitySegments(session:Session,state:string,municipality:string):Promise<SegmentKey[]> {
  const result:SegmentKey[]=[];
  for(const row of await readFunction(session,"SELECT * FROM rutasvzla.fn_consultar_vias($1, $2)",[state,municipality])) {
    const road=textField(row,"nombre_via");
    for(const segment of await readFunction(session,"SELECT * FROM rutasvzla.fn_consultar_tramos($1, $2, $3)",[state,municipality,road])) {
      result.push({state:state,municipality:municipality,road:road,number:finiteField(segment.numero_tramo)});
    }
  }
  return result;
}
