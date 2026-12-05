/**
 * @file page.tsx
 * @author Javier Otero
 * @brief RP-1: reporte real y filtros de competencia del ente.
 */
import {Suspense} from "react";
import {AppShell} from "@/components/layout/app-shell";
import {ConservationReport} from "@/components/views/heritage/conservation-report";
import type {ConservationMetrics,ConservationScope} from "@/components/views/heritage/conservation-report";
import {requireViewSession} from "@/server/authenticated-view";
import {conservationReport,conservationScope} from "@/server/repositories/reports";
import {stringField,finiteField} from "@/lib/routine-fields";
import {firstValue} from "@/server/lists";
import type {RawSearchParams} from "@/server/lists";

async function Content({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  const session=await requireViewSession(["rol_ente"]);
  const raw=await searchParams;
  const state=firstValue(raw.estado).slice(0,100);
  const municipality=firstValue(raw.municipio).slice(0,100);
  const scope:ConservationScope[]=[];
  for(const row of await conservationScope(session)) scope.push({state:stringField(row.nombre_estado),municipality:stringField(row.nombre_municipio)});
  let found=false;
  for(const row of scope)if((state===""||state===row.state)&&(municipality===""||municipality===row.municipality))found=true;
  let metrics:ConservationMetrics|null=null;
  if(found) {
    const result=await conservationReport(session,state||null,municipality||null);
    let average:number|null=null;
    if(result.dias_promedio_resolucion!==null)average=finiteField(result.dias_promedio_resolucion);
    metrics={available:finiteField(result.disponibles),restoring:finiteField(result.en_restauracion),
      temporary:finiteField(result.clausurados_temporalmente),permanent:finiteField(result.cerrados_permanentemente),
      active:finiteField(result.incidencias_activas),critical:finiteField(result.incidencias_criticas),averageDays:average};
  }
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}>
    <ConservationReport basePath="/reportes/conservacion-e-incidencias" scope={scope} state={state} municipality={municipality} metrics={metrics}/>
  </AppShell>;
}
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}){return <Suspense><Content searchParams={searchParams}/></Suspense>;}
