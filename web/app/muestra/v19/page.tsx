/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V19: RP-1 con filtros y estados de ejemplo.
 */
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { Callout } from "@/components/ui/callout";
import { ConservationReport } from "@/components/views/heritage/conservation-report";
import type { ConservationMetrics } from "@/components/views/heritage/conservation-report";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { StateSwitch } from "../state-switch";
const PATH="/muestra/v19";
const ROWS=[
  {state:"Miranda",municipality:"Chacao",available:4,restoring:1,temporary:1,permanent:0,active:2,critical:1,totalDays:12,resolved:3},
  {state:"Distrito Capital",municipality:"Libertador",available:3,restoring:1,temporary:0,permanent:1,active:1,critical:0,totalDays:6,resolved:2}
];

/** @brief Agrega únicamente fixtures para comprobar el estado del filtro de la muestra. */
async function Content({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  const raw=await searchParams;
  const empty=firstValue(raw.vacio)==="1";
  const state=firstValue(raw.estado);
  const municipality=firstValue(raw.municipio);
  let count=0,totalDays=0,resolved=0;
  const values:ConservationMetrics={available:0,restoring:0,temporary:0,permanent:0,active:0,critical:0,averageDays:null};
  for (const row of ROWS) {
    if(empty||(state!==""&&state!==row.state)||(municipality!==""&&municipality!==row.municipality))continue;
    count+=1;values.available+=row.available;values.restoring+=row.restoring;values.temporary+=row.temporary;values.permanent+=row.permanent;values.active+=row.active;values.critical+=row.critical;totalDays+=row.totalDays;resolved+=row.resolved;
  }
  if(resolved>0)values.averageDays=totalDays/resolved;
  let metrics:ConservationMetrics|null=null;
  if(count>0)metrics=values;
  return <AppShell role="rol_ente" user={{name:"Institución de muestra",detail:"sin sesión"}}>
    <StateSwitch states={[{label:"Con datos",href:PATH,active:!empty},{label:"Sin resultados",href:PATH+"?vacio=1",active:empty}]}/>
    <Callout tone="info">Indicadores ficticios para comprobar el diseño. Los reportes reales se calculan en PostgreSQL.</Callout>
    <div className="mt-5"><ConservationReport basePath={PATH} scope={ROWS} state={state} municipality={municipality} metrics={metrics}/></div>
  </AppShell>;
}
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}) {return <Suspense><Content searchParams={searchParams}/></Suspense>;}
