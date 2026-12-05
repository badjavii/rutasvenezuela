/**
 * @file territory-page.tsx
 * @author Javier Otero
 * @brief V13: listado y CRUD territorial real, sin fixtures.
 */
import {notFound} from "next/navigation";
import {AppShell} from "@/components/layout/app-shell";
import {TerritoryView,territoryPath} from "@/components/views/territory/territory-view";
import type {TerritoryViewRow} from "@/components/views/territory/territory-view";
import {requireViewSession} from "@/server/authenticated-view";
import {loadTerritoryLevel,loadMunicipalityOptions} from "@/server/territory-catalog";
import {saveTerritory,deleteTerritory} from "@/server/actions/operations";
import {firstValue,parseListParams} from "@/server/lists";
import type {RawSearchParams} from "@/server/lists";
import {listPage} from "@/server/list-page";
import {encodeKeyParts} from "@/lib/key-parts";
const ROOT="/admin/territorio";

function rowName(row:TerritoryViewRow):string {return row.parts[row.parts.length-1];}
function toRow(parts:string[]):TerritoryViewRow {return {parts:parts,blocked:""};}

/** @brief Consulta el nivel actual y utiliza el formulario compartido con acciones reales. */
export async function TerritoryPage({parent,searchParams}:{parent:string[];searchParams:Promise<RawSearchParams>}) {
  const session=await requireViewSession(["rol_administrador"]);
  if(parent.length>2) notFound();
  if(parent.length>0) {
    const previous=await loadTerritoryLevel(session,parent.slice(0,-1));
    let found=false;
    for(const item of previous) if(encodeKeyParts(item)===encodeKeyParts(parent)) found=true;
    if(!found) notFound();
  }
  const raw=await searchParams;
  const params=parseListParams(raw,{sortable:["name"],defaultSort:"name",pageSize:10});
  const rows=(await loadTerritoryLevel(session,parent)).map(toRow);
  const page=listPage(rows,params,rowName,rowName);
  const options:{value:string;label:string}[]=[];
  if(parent.length===1) {
    for(const item of await loadTerritoryLevel(session,[])) options.push({value:encodeKeyParts(item),label:item[0]});
  } else if(parent.length===2) {
    for(const item of await loadMunicipalityOptions(session)) options.push({value:item.value,label:item.detail+" / "+item.label});
  }
  let drawer:{row:TerritoryViewRow|null}|null=null;
  if(firstValue(raw.registrar)==="1") drawer={row:null};
  for(const row of rows) if(encodeKeyParts(row.parts)===firstValue(raw.editar)) drawer={row:row};
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}>
    <TerritoryView live rootPath={ROOT} basePath={territoryPath(ROOT,parent)} parent={parent} rows={page.rows} total={page.total} params={params} options={options} drawer={drawer} saveAction={saveTerritory} deleteAction={deleteTerritory}/>
  </AppShell>;
}
