/**
 * @file incident-read.ts
 * @author Javier Otero
 * @brief Datos autorizados de reporte y gestión de incidencias.
 */
import "server-only";
import type {Session} from "./db/session";
import {listIncidentTargets,listIncidentDetails} from "./repositories/incidents";
import {objectField,stringField,finiteField,arrayField,keyFields} from "@/lib/routine-fields";
import {encodeKeyParts} from "@/lib/key-parts";
import type {PickerOption} from "@/components/forms/multi-picker";

const HITO=["nombre_estado","nombre_municipio","nombre_parroquia","nombre_hito"];
const TRAMO=["nombre_estado","nombre_municipio","nombre_via"];

export interface IncidentViewRow {
  id:number;
  target:string;
  status:string;
  severity:string;
  limit:string;
  narrative:string;
}

/** @brief Adapta claves públicas de hitos y tramos a los selectores existentes. */
export async function loadIncidentOptions(session:Session):Promise<{landmarks:PickerOption[];segments:PickerOption[]}> {
  const result=await listIncidentTargets(session);
  const landmarks:PickerOption[]=[];
  const segments:PickerOption[]=[];
  for(const item of arrayField(result.hitos)) {
    const key=keyFields(objectField(item),HITO);
    landmarks.push({value:encodeKeyParts(key),label:key[3],detail:key.slice(0,3).join(" · ")});
  }
  for(const item of arrayField(result.tramos)) {
    const row=objectField(item);
    const key=[...keyFields(row,TRAMO),String(finiteField(row.numero_tramo))];
    segments.push({value:encodeKeyParts(key),label:key[2]+" · Tramo "+key[3],detail:key.slice(0,2).join(" · ")});
  }
  return {landmarks:landmarks,segments:segments};
}

/** @brief Presenta exclusivamente reportes y plazos efectivos devueltos por PostgreSQL. */
export async function loadIncidentRows(session:Session):Promise<IncidentViewRow[]> {
  const rows:IncidentViewRow[]=[];
  for(const row of await listIncidentDetails(session)) {
    let target="";
    if(row.hito!==null) target=keyFields(objectField(row.hito),HITO).reverse().join(" · ");
    else {
      const segments:string[]=[];
      for(const item of arrayField(row.tramos)) {
        const segment=objectField(item);
        segments.push(stringField(segment.nombre_via)+" · Tramo "+finiteField(segment.numero_tramo));
      }
      target=segments.join(" / ");
    }
    rows.push({id:finiteField(row.numero_reporte),target:target,status:stringField(row.estado_operativo),
      severity:stringField(row.nivel_severidad),limit:stringField(row.fecha_limite),narrative:stringField(row.narrativa_evento)});
  }
  return rows;
}
