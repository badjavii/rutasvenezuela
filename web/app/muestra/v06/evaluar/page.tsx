/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V06, pestaña Evaluar (HU-22), con estados de desarrollo.
 * @note Conserva el encabezado y navegación de Mis recorridos de Sebastián.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { MyTripsHeader } from "@/components/views/my-trips/my-trips-header";
import { ReviewView } from "@/components/views/my-trips/review-view";
import { Callout } from "@/components/ui/callout";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { StateSwitch } from "../../state-switch";
import { BASE_PATH,HISTORY } from "../sample";
import { reviewTrips } from "./sample";
import { publishReviewSample } from "./actions";

export const metadata:Metadata={title:"Evaluar · Muestra"};
const PATH=BASE_PATH+"/evaluar";

/** @brief Casos de UI-V06-06 a UI-V06-09 y estado vacío. */
async function Content({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  const raw=await searchParams;
  const variant=firstValue(raw.estado);
  let trips=reviewTrips();
  let initialId=109215;
  let kind:"ruta"|"hito"="ruta";
  if (variant==="hito") {initialId=98340;kind="hito";}
  if (variant==="sincompletar") initialId=98340;
  if (variant==="usado") initialId=101877;
  if (variant==="vacio") trips=[];
  return <>
    <StateSwitch states={[{label:"Evaluar ruta",href:PATH,active:variant===""},{label:"Evaluar hito",href:PATH+"?estado=hito",active:variant==="hito"},{label:"Ruta sin completar",href:PATH+"?estado=sincompletar",active:variant==="sincompletar"},{label:"Recorrido ya usado",href:PATH+"?estado=usado",active:variant==="usado"},{label:"Sin recorridos",href:PATH+"?estado=vacio",active:variant==="vacio"}]}/>
    <div className="mb-4"><Callout tone="info">Muestra de desarrollo: objetivos y resultados ficticios. No se guardan evaluaciones ni se crea una sesión.</Callout></div>
    <ReviewView key={variant} trips={trips} initialId={initialId} initialKind={kind} action={publishReviewSample}/>
  </>;
}
export default function EvaluatePreviewPage({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  return <AppShell role="rol_visitante" user={{name:"Visitante de muestra",detail:"sin sesión"}}>
    <MyTripsHeader basePath={BASE_PATH} active="evaluar" counts={{active:1,history:HISTORY.length}}/>
    <div className="mt-5"><Suspense><Content searchParams={searchParams}/></Suspense></div>
  </AppShell>;
}
