/**
 * @file landmark-profile.tsx
 * @author Javier Otero
 * @brief Ficha patrimonial del visitante (HU-01).
 * @security Recibe únicamente rutas visibles ya filtradas por el gestor.
 */
import Link from "next/link";
import { PageHeader } from "@/components/ui/page-header";
import { Badge } from "@/components/ui/badge";
import { EmptyState } from "@/components/ui/empty-state";
export interface LandmarkProfileData {
  name:string;territory:string;categories:string[];status:string;description:string;freeAccess:boolean;
  latitude:number;longitude:number;elevation:number;hours:string[];
  events:{name:string;date:string}[];routes:{name:string;kind:string;href:string}[];
}
/** @brief Presenta los datos del hito, eventos y rutas autorizadas. */
export function LandmarkProfile({data}:{data:LandmarkProfileData}) {
  function category(name:string){return <Badge key={name} tone="neutral">{name}</Badge>;}
  function hour(value:string){return <li key={value}>{value}</li>;}
  function event(value:{name:string;date:string}){return <li key={value.name+value.date} className="border-t border-line py-3"><p className="font-medium">{value.name}</p><p className="text-xs text-muted">{value.date}</p></li>;}
  function route(value:{name:string;kind:string;href:string}){return <li key={value.href} className="border-t border-line py-3"><Link href={value.href} className="font-medium text-accent hover:underline">{value.name}</Link><p className="text-xs text-muted">{value.kind}</p></li>;}
  return <>
    <PageHeader title={data.name} description={data.territory}/>
    <div className="mt-3 flex flex-wrap gap-2"><Badge tone="ok">{data.status}</Badge>{data.categories.map(category)}</div>
    <div className="mt-5 grid gap-4 md:grid-cols-2">
      <section className="rounded-[12px] border border-line bg-surface p-5"><h2 className="text-sm font-semibold">Ficha patrimonial</h2><p className="mt-3 text-sm text-ink-2">{data.description}</p><h3 className="mt-4 text-sm font-medium">Ubicación</h3><p className="num mt-1 text-xs text-muted">{data.latitude}, {data.longitude} · Elevación {data.elevation} m</p><h3 className="mt-4 text-sm font-medium">Horario</h3>{data.freeAccess && <p className="mt-1 text-sm">Libre acceso</p>}{!data.freeAccess && <ul className="mt-1 grid gap-1 text-sm">{data.hours.map(hour)}</ul>}</section>
      <section className="rounded-[12px] border border-line bg-surface p-5"><h2 className="text-sm font-semibold">Eventos culturales</h2>{data.events.length===0 && <EmptyState title="Sin eventos"/>}{data.events.length>0&&<ul className="mt-3">{data.events.map(event)}</ul>}</section>
    </div>
    <section className="mt-4 rounded-[12px] border border-line bg-surface p-5"><h2 className="text-sm font-semibold">Rutas que incluyen este hito</h2>{data.routes.length===0&&<EmptyState title="El hito no está en ninguna ruta visible"/>}{data.routes.length>0&&<ul className="mt-3">{data.routes.map(route)}</ul>}</section>
  </>;
}
