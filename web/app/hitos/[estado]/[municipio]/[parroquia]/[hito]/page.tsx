/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V03: ficha patrimonial autorizada del visitante.
 */
import {Suspense} from "react";
import {notFound} from "next/navigation";
import {AppShell} from "@/components/layout/app-shell";
import {LandmarkProfile} from "@/components/views/heritage/landmark-profile";
import {requireViewSession} from "@/server/authenticated-view";
import {loadLandmarkProfile} from "@/server/heritage-read";
type Key={estado:string;municipio:string;parroquia:string;hito:string};

async function Content({params}:{params:Promise<Key>}) {
  const session=await requireViewSession(["rol_visitante"]);
  const key=await params;
  for(const value of [key.estado,key.municipio,key.parroquia,key.hito]) if(value.length===0 || value.length>100) notFound();
  const data=await loadLandmarkProfile(session,{state:key.estado,municipality:key.municipio,parish:key.parroquia,name:key.hito});
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}><LandmarkProfile data={data}/></AppShell>;
}
export default function Page(props:{params:Promise<Key>}) {return <Suspense><Content {...props}/></Suspense>;}
