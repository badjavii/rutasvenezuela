/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V05: realidad aumentada móvil, estados con y sin recursos cercanos.
 */
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { ArViewer } from "@/components/views/heritage/ar-viewer";
import type { ArAnchor } from "@/components/views/heritage/ar-viewer";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { StateSwitch } from "../state-switch";
const PATH="/muestra/v05";
const ANCHORS: ArAnchor[]=[
  {key:"demo-1",name:"Centro histórico de demostración",distance:0,altitude:2,radius:25,pose:{azimuth:30,inclination:0,rotation:0,scale:1},resource:{path:"/models/demo.gltf",format:"gltf",description:"Cubo tridimensional de prueba"},links:["https://example.org"]},
  {key:"demo-2",name:"Centro histórico de demostración · segundo anclaje",distance:5.5,altitude:3,radius:15,pose:{azimuth:60,inclination:15,rotation:0,scale:0.8},resource:{path:"/models/demo.gltf",format:"gltf",description:"Malla reutilizada de prueba"},links:[]}
];
async function Content({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  const raw=await searchParams;
  const empty=firstValue(raw.vacio)==="1";
  let anchors = ANCHORS;
  if (empty) anchors = [];
  return <AppShell role="rol_visitante" user={{name:"Visitante de muestra",detail:"sin sesión"}}>
    <StateSwitch states={[{label:"Con recurso",href:PATH,active:!empty},{label:"Sin recursos",href:PATH+"?vacio=1",active:empty}]}/>
    <PageHeader title="Realidad aumentada" description="Recursos tridimensionales de hitos cercanos. Datos ficticios para comprobar el visor móvil."/>
    <div className="mt-5"><ArViewer key={String(empty)} anchors={anchors}/></div>
  </AppShell>;
}
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  return <Suspense><Content searchParams={searchParams}/></Suspense>;
}
