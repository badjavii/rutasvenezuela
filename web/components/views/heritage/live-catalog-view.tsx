/**
 * @file live-catalog-view.tsx
 * @author Javier Otero
 * @brief Presentación de catálogos V14/V15 con datos y acciones reales.
 * @note Reutiliza DataTable, Drawer, CatalogForm y ConfirmDelete del diseño común.
 */
import Link from "next/link";
import {notFound} from "next/navigation";
import {AppShell} from "@/components/layout/app-shell";
import {PageHeader} from "@/components/ui/page-header";
import {TabLinks} from "@/components/ui/tab-links";
import {Badge} from "@/components/ui/badge";
import {Icon} from "@/components/ui/icon";
import {buttonClass} from "@/components/ui/button";
import {DataTable} from "@/components/data-table/data-table";
import type {DataColumn,DataRow} from "@/components/data-table/data-table";
import {Drawer} from "@/components/forms/drawer";
import {ConfirmDelete} from "@/components/forms/confirm-delete";
import {CatalogForm} from "./catalog-form";
import {firstValue,parseListParams} from "@/server/lists";
import type {RawSearchParams} from "@/server/lists";
import {listPage} from "@/server/list-page";
import {requireViewSession} from "@/server/authenticated-view";
import {loadCatalog} from "@/server/catalog-read";
import type {LiveCatalogRow} from "@/server/catalog-read";
import {saveCatalog,deleteCatalog} from "@/server/actions/operations";

const COLUMNS:DataColumn[]=[{key:"name",label:"Registro",sortable:true},{key:"detail",label:"Detalle"},{key:"status",label:"Estado",sortable:true},{key:"actions",label:"Acciones",align:"right"}];
function search(row:LiveCatalogRow):string{return row.name+" "+row.detail;}
function sort(row:LiveCatalogRow,column:string):string{if(column==="status")return row.status;return row.name;}

/** @brief Lee una pestaña autorizada, sin muestras ni identidad suministrada por el cliente. */
export async function LiveCatalogView({view,tab,searchParams}:{view:"hitos"|"realidad-aumentada";tab:string;searchParams:Promise<RawSearchParams>}) {
  const session=await requireViewSession(["rol_administrador"]);
  let allowed=[{id:"hitos",label:"Hitos"},{id:"categorias",label:"Categorías"},{id:"eventos",label:"Eventos"}];
  let title="Hitos y eventos";
  if(view==="realidad-aumentada"){
    allowed=[{id:"anclajes",label:"Anclajes"},{id:"recursos",label:"Recursos 3D"}];title="Realidad aumentada";
  }
  let known=false;
  for(const item of allowed)if(item.id===tab)known=true;
  if(!known)notFound();
  const config=await loadCatalog(session,tab);
  if(config===null)notFound();
  const root="/admin/"+view;
  const path=root+"/"+tab;
  const raw=await searchParams;
  const params=parseListParams(raw,{sortable:["name","status"],defaultSort:"name",pageSize:10});
  const page=listPage(config.rows,params,search,sort);
  const tabs=[];
  for(const item of allowed){
    let count:number|null=null;
    if(item.id===tab)count=config.rows.length;
    tabs.push({id:item.id,label:item.label,href:root+"/"+item.id,count:count});
  }
  function toRow(row:LiveCatalogRow):DataRow{
    const edit=path+"?"+new URLSearchParams({editar:row.key}).toString();
    return {id:row.key,cells:{
      name:<Link className="font-medium text-accent hover:underline" href={edit} scroll={false}>{row.name}</Link>,
      detail:row.detail,status:<Badge tone="neutral">{row.status}</Badge>,
      actions:<div className="flex justify-end gap-1">
        <Link className="grid h-8 w-8 place-items-center rounded-lg text-muted hover:bg-side" aria-label={"Editar "+row.name} href={edit} scroll={false}><Icon name="pencil" size={16}/></Link>
        <ConfirmDelete itemLabel={row.name} description="El gestor comprobará las dependencias." action={deleteCatalog} fields={{tab:tab,key:row.key}}/>
      </div>
    }};
  }
  let selected:LiveCatalogRow|null=null;
  for(const row of config.rows)if(row.key===firstValue(raw.editar))selected=row;
  let drawerTitle="Registrar "+config.singular;
  let values:Record<string,string>={};
  let previous="";
  if(selected!==null){drawerTitle="Editar "+selected.name;values=selected.values;previous=selected.key;}
  const showDrawer=selected!==null||firstValue(raw.registrar)==="1";
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}>
    <PageHeader title={title} description="Administración del patrimonio turístico." action={<Link href={path+"?registrar=1"} scroll={false} className={buttonClass("primary")}><Icon name="plus" size={16}/> Registrar {config.singular}</Link>}/>
    <div className="mt-4"><TabLinks tabs={tabs} active={tab} label={title}/></div>
    <DataTable basePath={path} params={params} columns={COLUMNS} rows={page.rows.map(toRow)} total={page.total} itemLabel={config.label.toLowerCase()} searchPlaceholder={"Buscar "+config.singular} emptyTitle="No hay registros" emptyText="Prueba otra búsqueda."/>
    {showDrawer && <Drawer title={drawerTitle} closeHref={path}><CatalogForm key={previous||"new"} tab={tab} previous={previous} values={values} fields={config.fields} action={saveCatalog}/></Drawer>}
  </AppShell>;
}
