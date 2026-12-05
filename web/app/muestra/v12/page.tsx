/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V12: gestión de incidencias (HU-20/36/37).
 */
import Link from "next/link";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { Badge } from "@/components/ui/badge";
import type { BadgeTone } from "@/components/ui/badge";
import { Callout } from "@/components/ui/callout";
import { buttonClass } from "@/components/ui/button";
import { DataTable } from "@/components/data-table/data-table";
import type { DataColumn,DataRow } from "@/components/data-table/data-table";
import { Drawer } from "@/components/forms/drawer";
import { IncidentManagementForm } from "@/components/views/heritage/incident-forms";
import { firstValue,parseListParams } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { samplePage } from "../sample-page";
import { INCIDENTS,sampleIncident } from "../incident-sample";
import type { SampleIncident } from "../incident-sample";
import { incidentActionError } from "../heritage-preview";
import { manageSample } from "../incident-actions";

const PATH="/muestra/v12";
const COLUMNS:DataColumn[]=[{key:"id",label:"Reporte",sortable:true},{key:"target",label:"Objetivo"},{key:"status",label:"Estado",sortable:true},{key:"severity",label:"Severidad"},{key:"limit",label:"Plazo"},{key:"actions",label:"Acciones",align:"right"}];
function search(row:SampleIncident):string {return String(row.id)+" "+row.target+" "+row.status;}
function sort(row:SampleIncident,column:string):number|string {if(column==="status")return row.status;return row.id;}
function tone(status:string):BadgeTone {if(status==="activa")return "ok";if(status==="preliminar"||status==="vencida")return "warn";return "neutral";}

/** @brief Representa las acciones disponibles y los rechazos del gestor. */
async function Content({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  const raw=await searchParams;
  const params=parseListParams(raw,{sortable:["id","status"],defaultSort:"id",pageSize:10});
  function visible(row:SampleIncident):boolean {return row.competent;}
  const page=samplePage(INCIDENTS.filter(visible),params,search,sort);
  const selected=sampleIncident(firstValue(raw.reporte));
  const operation=firstValue(raw.accion);
  function toRow(row:SampleIncident):DataRow {
    const actions=[];
    for (const name of ["verificar","prorrogar","cerrar"]) {
      if (incidentActionError(row.status,name,row.competent)==="") {
        actions.push(<Link key={name} href={PATH+"?"+new URLSearchParams({reporte:String(row.id),accion:name}).toString()} className={buttonClass("ghost")} scroll={false}>{name}</Link>);
      }
    }
    return {id:String(row.id),cells:{id:<span className="num">#{row.id}</span>,target:row.target,status:<Badge tone={tone(row.status)}>{row.status}</Badge>,severity:row.severity,limit:row.limit,actions:<div className="flex flex-wrap justify-end gap-1">{actions}</div>}};
  }
  return <AppShell role="rol_funcionario" user={{name:"Funcionario de muestra",detail:"sin sesión"}}>
    <PageHeader title="Incidencias" description="Verificación, prórrogas y cierre de reportes dentro de la competencia institucional." action={<Link href="/muestra/v09?actor=funcionario" className={buttonClass("primary")}>Reportar incidencia</Link>}/>
    <div className="mt-4"><Callout tone="info">Muestra de desarrollo. <Link className="underline" href={PATH+"?reporte=24&accion=cerrar"}>Ver escenario de cierre sin competencia</Link>.</Callout></div>
    <DataTable basePath={PATH} params={params} columns={COLUMNS} rows={page.rows.map(toRow)} total={page.total} itemLabel="incidencias" searchPlaceholder="Buscar reporte" emptyTitle="No hay incidencias" emptyText="Prueba otra búsqueda."/>
    {selected!==null && ["verificar","prorrogar","cerrar"].includes(operation) && <Drawer title={operation+" reporte #"+selected.id} closeHref={PATH}>
      <div className="px-6 pt-4"><Badge tone={tone(selected.status)}>{selected.status}</Badge><p className="mt-2 text-sm text-muted">{selected.competent && selected.narrative}</p></div>
      <IncidentManagementForm key={String(selected.id)+operation} id={selected.id} limit={selected.limit} operation={operation} action={manageSample}/>
    </Drawer>}
  </AppShell>;
}
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  return <Suspense><Content searchParams={searchParams}/></Suspense>;
}
