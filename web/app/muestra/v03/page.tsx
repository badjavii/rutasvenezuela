/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V03: muestra de ficha patrimonial con y sin rutas.
 */
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { Callout } from "@/components/ui/callout";
import { LandmarkProfile } from "@/components/views/heritage/landmark-profile";
import type { LandmarkProfileData } from "@/components/views/heritage/landmark-profile";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { StateSwitch } from "../state-switch";
const PATH="/muestra/v03";
async function Content({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  const raw=await searchParams;
  const empty=firstValue(raw.vacio)==="1";
  const data:LandmarkProfileData={name:"Centro histórico de demostración",territory:"Distrito Capital · Libertador · Catedral",categories:["Patrimonio histórico"],status:"disponible",description:"Ficha ficticia para verificar la presentación del patrimonio.",freeAccess:true,latitude:10.5061,longitude:-66.9145,elevation:900,hours:[],events:[{name:"Jornada cultural de demostración",date:"2026-12-08"}],routes:[]};
  if(!empty)data.routes.push({name:"Ruta Fundacional de Caracas",kind:"Fija · muestra",href:"/muestra/v04"});
  return <AppShell role="rol_visitante" user={{name:"Visitante de muestra",detail:"sin sesión"}}>
    <StateSwitch states={[{label:"Con rutas",href:PATH,active:!empty},{label:"Sin rutas",href:PATH+"?vacio=1",active:empty}]}/>
    <Callout tone="info">Datos ficticios; no representa una consulta al gestor.</Callout><div className="mt-5"><LandmarkProfile data={data}/></div>
  </AppShell>;
}
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}){return <Suspense><Content searchParams={searchParams}/></Suspense>;}
