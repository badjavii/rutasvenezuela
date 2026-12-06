/**
 * @file page.tsx
 * @author Javier Otero
 * @brief VA-4: pestaña de seguridad real, compatible con routeHref de Sebastián.
 */
import Link from "next/link";
import {Suspense} from "react";
import {notFound} from "next/navigation";
import {AppShell} from "@/components/layout/app-shell";
import {PageHeader} from "@/components/ui/page-header";
import {SafetyPanel} from "@/components/views/heritage/safety-panel";
import {buttonClass} from "@/components/ui/button";
import {routeHref} from "@/lib/route-links";
import {requireViewSession} from "@/server/authenticated-view";
import {loadRouteSafety} from "@/server/heritage-read";
import {decodePathSegments} from "@/lib/path-params";
type Key={estado:string;municipio:string;nombre:string};
async function Content({params}:{params:Promise<Key>}){
  const session=await requireViewSession(["rol_visitante"]);
  const key=await params;
  const parts=decodePathSegments([key.estado,key.municipio,key.nombre]);
  if(parts===null)notFound();
  const route={state:parts[0],municipality:parts[1],name:parts[2]};
  const result=await loadRouteSafety(session,route);
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}>
    <PageHeader title={route.name} description="Seguridad de la ruta" action={<Link href={routeHref(route)} className={buttonClass("ghost")}>Volver a la ruta</Link>}/>
    <div className="mt-4"><SafetyPanel result={result}/></div>
  </AppShell>;
}
export default function Page(props:{params:Promise<Key>}){return <Suspense><Content {...props}/></Suspense>;}
