/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V05: búsqueda real de proximidad para el visitante.
 */
import {Suspense} from "react";
import {AppShell} from "@/components/layout/app-shell";
import {PageHeader} from "@/components/ui/page-header";
import {NearbySearch} from "@/components/views/heritage/nearby-search";
import {requireViewSession} from "@/server/authenticated-view";
import {lookupNearby} from "@/server/actions/nearby";
async function Content(){
  const session=await requireViewSession(["rol_visitante"]);
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}>
    <PageHeader title="Realidad aumentada" description="Consulta recursos tridimensionales cercanos."/>
    <div className="mt-4"><NearbySearch action={lookupNearby}/></div>
  </AppShell>;
}
export default function Page(){return <Suspense><Content/></Suspense>;}
