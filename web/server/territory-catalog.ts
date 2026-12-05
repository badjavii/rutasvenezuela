/**
 * @file territory-catalog.ts
 * @author Javier Otero
 * @brief Adaptación de territorio para los selectores administrativos.
 */
import "server-only";
import type {Session} from "./db/session";
import {listStates,listMunicipalities,listParishes} from "./repositories/territory";
import {encodeKeyParts} from "@/lib/key-parts";
import type {PickerOption} from "@/components/forms/multi-picker";

/** @brief Lee un nivel de la jerarquía usando solo las rutinas autorizadas. */
export async function loadTerritoryLevel(session:Session,parent:string[]):Promise<string[][]> {
  const rows:string[][]=[];
  if(parent.length===0) {
    for(const row of await listStates(session)) rows.push([row.name]);
  } else if(parent.length===1) {
    for(const row of await listMunicipalities(session,parent[0])) rows.push([row.state,row.name]);
  } else if(parent.length===2) {
    for(const row of await listParishes(session,parent[0],parent[1])) rows.push([row.state,row.municipality,row.name]);
  }
  return rows;
}

/** @brief Reúne los municipios de los estados para los formularios de administración. */
export async function loadMunicipalityOptions(session:Session):Promise<PickerOption[]> {
  const result:PickerOption[]=[];
  for(const state of await listStates(session)) {
    for(const row of await listMunicipalities(session,state.name)) {
      result.push({value:encodeKeyParts([row.state,row.name]),label:row.name,detail:row.state});
    }
  }
  return result;
}
