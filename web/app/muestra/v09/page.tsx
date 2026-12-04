/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V09: reporte de incidencias (HU-19).
 */
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { Callout } from "@/components/ui/callout";
import { IncidentReportForm } from "@/components/views/heritage/incident-forms";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import type { ActorRole } from "@/server/db/session";
import { StateSwitch } from "../state-switch";
import { LANDMARK_OPTIONS,SEGMENT_OPTIONS } from "../catalog-sample";
import { reportSample } from "../incident-actions";

/** @brief Alterna las variantes de visitante y funcionario sin crear una sesión. */
async function Content({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  const raw=await searchParams;
  const official=firstValue(raw.actor)==="funcionario";
  let role:ActorRole="rol_visitante";
  let variant="visitante";
  if (official) {role="rol_funcionario";variant="funcionario";}
  return <AppShell role={role} user={{name:"Usuario de muestra",detail:"sin sesión"}}>
    <StateSwitch states={[{label:"Visitante",href:"/muestra/v09",active:!official},{label:"Funcionario",href:"/muestra/v09?actor=funcionario",active:official}]}/>
    <PageHeader title="Reportar incidencia" description="Identifica el objetivo afectado y describe el evento."/>
    <div className="mt-4 grid max-w-3xl gap-4">
      <Callout tone="info">Muestra sin persistencia. El número y estado del reporte real son asignados por PostgreSQL.</Callout>
      <IncidentReportForm key={variant} landmarks={LANDMARK_OPTIONS} segments={SEGMENT_OPTIONS} variant={variant} action={reportSample}/>
    </div>
  </AppShell>;
}
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  return <Suspense><Content searchParams={searchParams}/></Suspense>;
}
