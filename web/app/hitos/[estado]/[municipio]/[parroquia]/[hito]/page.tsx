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
import {decodePathSegments} from "@/lib/path-params";
type Key={estado:string;municipio:string;parroquia:string;hito:string};

async function Content({params}:{params:Promise<Key>}) {
  const session=await requireViewSession(["rol_visitante"]);
  const key=await params;
  const parts=decodePathSegments([key.estado,key.municipio,key.parroquia,key.hito]);
  if(parts===null) notFound();
  const data=await loadLandmarkProfile(session,{state:parts[0],municipality:parts[1],parish:parts[2],name:parts[3]});
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}><LandmarkProfile data={data}/></AppShell>;
}
export default function Page(props:{params:Promise<Key>}) {return <Suspense><Content {...props}/></Suspense>;}
