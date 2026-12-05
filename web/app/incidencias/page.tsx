/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V12: gestión de incidencias dentro de la competencia institucional.
 */
import Link from "next/link";
import {Suspense} from "react";
import {AppShell} from "@/components/layout/app-shell";
import {PageHeader} from "@/components/ui/page-header";
import {Badge} from "@/components/ui/badge";
import type {BadgeTone} from "@/components/ui/badge";
import {buttonClass} from "@/components/ui/button";
import {DataTable} from "@/components/data-table/data-table";
import type {DataColumn,DataRow} from "@/components/data-table/data-table";
import {Drawer} from "@/components/forms/drawer";
import {IncidentManagementForm} from "@/components/views/heritage/incident-forms";
import {firstValue,parseListParams} from "@/server/lists";
import type {RawSearchParams} from "@/server/lists";
import {listPage} from "@/server/list-page";
import {requireViewSession} from "@/server/authenticated-view";
import {loadIncidentRows} from "@/server/incident-read";
import type {IncidentViewRow} from "@/server/incident-read";
import {manageIncidentAction} from "@/server/actions/operations";

const PATH="/incidencias";
const COLUMNS:DataColumn[]=[{key:"id",label:"Reporte",sortable:true},{key:"target",label:"Objetivo"},{key:"status",label:"Estado",sortable:true},{key:"severity",label:"Severidad"},{key:"limit",label:"Plazo efectivo"},{key:"actions",label:"Acciones",align:"right"}];
function search(row:IncidentViewRow):string {return String(row.id)+" "+row.target+" "+row.status;}
function sort(row:IncidentViewRow,column:string):string|number {if(column==="status")return row.status;return row.id;}
function tone(status:string):BadgeTone {if(status==="activa")return "ok";if(status==="preliminar"||status==="vencida")return "warn";return "neutral";}

/** @brief Indica qué formularios mostrar; no autoriza escrituras. */
function canShow(status:string,action:string):boolean {
  if(action==="verificar")return status==="preliminar";
  if(action==="prorrogar")return status==="activa"||status==="vencida";
  if(action==="cerrar")return status==="activa";
  return false;
}

async function Content({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  const session=await requireViewSession(["rol_funcionario"]);
  const raw=await searchParams;
  const params=parseListParams(raw,{sortable:["id","status"],defaultSort:"id",pageSize:10});
  const rows=await loadIncidentRows(session);
  const page=listPage(rows,params,search,sort);
  let selected:IncidentViewRow|null=null;
  for(const row of rows)if(String(row.id)===firstValue(raw.reporte))selected=row;
  const operation=firstValue(raw.accion);
  function toRow(row:IncidentViewRow):DataRow {
    const actions=[];
    for(const name of ["verificar","prorrogar","cerrar"]) {
      if(canShow(row.status,name))actions.push(<Link key={name} href={PATH+"?"+new URLSearchParams({reporte:String(row.id),accion:name}).toString()} className={buttonClass("ghost")} scroll={false}>{name}</Link>);
    }
    return {id:String(row.id),cells:{id:<span className="num">#{row.id}</span>,target:row.target,status:<Badge tone={tone(row.status)}>{row.status}</Badge>,severity:row.severity,limit:row.limit,actions:<div className="flex flex-wrap justify-end gap-1">{actions}</div>}};
  }
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}>
    <PageHeader title="Incidencias" description="Verificación, prórrogas y cierre dentro de la competencia institucional." action={<Link href="/incidencias/nueva" className={buttonClass("primary")}>Reportar incidencia</Link>}/>
    <DataTable basePath={PATH} params={params} columns={COLUMNS} rows={page.rows.map(toRow)} total={page.total} itemLabel="incidencias" searchPlaceholder="Buscar reporte" emptyTitle="No hay incidencias" emptyText="Prueba otra búsqueda."/>
    {selected!==null && canShow(selected.status,operation) && <Drawer title={operation+" reporte #"+selected.id} closeHref={PATH}>
      <div className="px-6 pt-4"><Badge tone={tone(selected.status)}>{selected.status}</Badge><p className="mt-2 text-sm text-muted">{selected.narrative}</p></div>
      <IncidentManagementForm key={String(selected.id)+operation} id={selected.id} limit={selected.limit} operation={operation} action={manageIncidentAction}/>
    </Drawer>}
  </AppShell>;
}
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}){return <Suspense><Content searchParams={searchParams}/></Suspense>;}
