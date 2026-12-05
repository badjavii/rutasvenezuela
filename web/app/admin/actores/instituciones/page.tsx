/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V18: instituciones y competencias desde PostgreSQL.
 */
import {Suspense} from "react";
import {AppShell} from "@/components/layout/app-shell";
import {InstitutionsView} from "@/components/views/actors/institutions-view";
import type {InstitutionViewRow} from "@/components/views/actors/institution-form";
import {requireViewSession} from "@/server/authenticated-view";
import {listInstitutions,listCompetencies} from "@/server/repositories/institutions";
import {loadMunicipalityOptions} from "@/server/territory-catalog";
import {saveInstitution,deleteInstitution} from "@/server/actions/operations";
import {firstValue,parseListParams} from "@/server/lists";
import type {RawSearchParams} from "@/server/lists";
import {listPage} from "@/server/list-page";

function text(row:InstitutionViewRow):string {return row.name+" "+row.rif;}
function sort(row:InstitutionViewRow,column:string):string {if(column==="level") return row.level;return row.name;}
async function Content({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  const session=await requireViewSession(["rol_administrador"]);
  const raw=await searchParams;
  const params=parseListParams(raw,{sortable:["name","level"],defaultSort:"name",pageSize:10});
  const rows:InstitutionViewRow[]=[];
  for(const row of await listInstitutions(session)) {
    const municipalities:string[][]=[];
    for(const item of await listCompetencies(session,row.rif)) municipalities.push([item.state,item.municipality]);
    rows.push({...row,municipalities:municipalities,blocked:""});
  }
  const page=listPage(rows,params,text,sort);
  let drawer:{institution:InstitutionViewRow|null}|null=null;
  if(firstValue(raw.registrar)==="1") drawer={institution:null};
  for(const row of rows) if(row.rif===firstValue(raw.editar)) drawer={institution:row};
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}>
    <InstitutionsView live basePath="/admin/actores" counts={{instituciones:rows.length}} params={params} rows={page.rows} total={page.total} options={await loadMunicipalityOptions(session)} drawer={drawer} saveAction={saveInstitution} deleteAction={deleteInstitution}/>
  </AppShell>;
}
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}) {return <Suspense><Content searchParams={searchParams}/></Suspense>;}
