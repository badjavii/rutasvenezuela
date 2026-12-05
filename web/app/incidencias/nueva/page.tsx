/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V09: formulario real con catálogo y sesión del actor.
 */
import {Suspense} from "react";
import {AppShell} from "@/components/layout/app-shell";
import {PageHeader} from "@/components/ui/page-header";
import {IncidentReportForm} from "@/components/views/heritage/incident-forms";
import {requireViewSession} from "@/server/authenticated-view";
import {loadIncidentOptions} from "@/server/incident-read";
import {reportIncidentAction} from "@/server/actions/operations";

async function Content() {
  const session=await requireViewSession(["rol_visitante","rol_guia","rol_funcionario"]);
  const options=await loadIncidentOptions(session);
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}>
    <PageHeader title="Reportar incidencia" description="Identifica el objetivo afectado y describe el evento."/>
    <div className="mt-4 max-w-3xl"><IncidentReportForm landmarks={options.landmarks} segments={options.segments} variant={session.role} action={reportIncidentAction}/></div>
  </AppShell>;
}
export default function Page(){return <Suspense><Content/></Suspense>;}
