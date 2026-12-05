/**
 * @file catalog-preview.tsx
 * @author Javier Otero
 * @brief Muestras administrativas V14 y V15 con los componentes compartidos.
 */
import Link from "next/link";
import { notFound } from "next/navigation";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { TabLinks } from "@/components/ui/tab-links";
import { Callout } from "@/components/ui/callout";
import { Badge } from "@/components/ui/badge";
import { Icon } from "@/components/ui/icon";
import { buttonClass } from "@/components/ui/button";
import { DataTable } from "@/components/data-table/data-table";
import type { DataColumn,DataRow } from "@/components/data-table/data-table";
import { Drawer } from "@/components/forms/drawer";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import { CatalogForm } from "@/components/views/heritage/catalog-form";
import { firstValue,parseListParams } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { samplePage } from "./sample-page";
import { catalogConfig } from "./catalog-sample";
import type { CatalogRow } from "./catalog-sample";
import { saveCatalogSample,deleteCatalogSample } from "./catalog-actions";

const COLUMNS: DataColumn[] = [
  {key:"name",label:"Registro",sortable:true},{key:"detail",label:"Detalle"},{key:"status",label:"Estado",sortable:true},{key:"actions",label:"Acciones",align:"right"}
];
function search(row: CatalogRow): string { return row.name+" "+row.detail; }
function sort(row: CatalogRow,column: string): string { if (column === "status") return row.status; return row.name; }

/**
 * Presenta listado, búsqueda, orden, edición y eliminación simulados.
 * @param props - Vista, pestaña y parámetros de URL.
 * @note El AppShell es una representación de rol, no una sesión.
 */
export async function CatalogPreview({ view,tab,searchParams }: { view:"v14"|"v15";tab:string;searchParams:Promise<RawSearchParams> }) {
  const allowed = ["hitos","categorias","eventos"];
  let title = "Hitos y eventos";
  if (view === "v15") { allowed.splice(0,allowed.length,"anclajes","recursos"); title = "Realidad aumentada"; }
  const config = catalogConfig(tab);
  if (config === null || !allowed.includes(tab)) notFound();
  const root = "/muestra/"+view;
  const path = root+"/"+tab;
  const raw = await searchParams;
  const params = parseListParams(raw,{sortable:["name","status"],defaultSort:"name",pageSize:10});
  const page = samplePage(config.rows,params,search,sort);
  const tabs = [];
  for (const item of allowed) {
    const other = catalogConfig(item);
    if (other !== null) tabs.push({id:item,label:other.label,href:root+"/"+item,count:other.rows.length});
  }
  function toRow(row: CatalogRow): DataRow {
    const edit = path+"?"+new URLSearchParams({editar:row.key}).toString();
    return {id:row.key,cells:{
      name:<Link className="font-medium text-accent hover:underline" href={edit} scroll={false}>{row.name}</Link>,
      detail:row.detail,status:<Badge tone="neutral">{row.status}</Badge>,
      actions:<div className="flex justify-end gap-1">
        <Link className="grid h-8 w-8 place-items-center rounded-lg text-muted hover:bg-side" aria-label={"Editar "+row.name} href={edit} scroll={false}><Icon name="pencil" size={16}/></Link>
        <ConfirmDelete itemLabel={row.name} description="La base de datos comprobará las dependencias." action={deleteCatalogSample} fields={{tab:tab,key:row.key}} />
      </div>
    }};
  }
  let selected: CatalogRow | null = null;
  for (const row of config.rows) if (row.key === firstValue(raw.editar)) selected = row;
  let drawerTitle = "Registrar "+config.singular;
  let values: Record<string,string> = {};
  let previous = "";
  if (selected !== null) { drawerTitle="Editar "+selected.name; values=selected.values; previous=selected.key; }
  const showDrawer = selected !== null || firstValue(raw.registrar)==="1";
  return <AppShell role="rol_administrador" user={{name:"Administrador de muestra",detail:"sin sesión"}}>
    <PageHeader title={title} description="Administración del patrimonio turístico." action={<Link href={path+"?registrar=1"} scroll={false} className={buttonClass("primary")}><Icon name="plus" size={16}/> Registrar {config.singular}</Link>}/>
    <div className="mt-4"><TabLinks tabs={tabs} active={tab} label={title}/></div>
    <div className="mt-4"><Callout tone="info">Muestra de desarrollo: operaciones simuladas, sin persistencia ni conexión al gestor.</Callout></div>
    <DataTable basePath={path} params={params} columns={COLUMNS} rows={page.rows.map(toRow)} total={page.total} itemLabel={config.label.toLowerCase()} searchPlaceholder={"Buscar "+config.singular} emptyTitle="No hay registros" emptyText="Prueba otra búsqueda."/>
    {showDrawer && <Drawer title={drawerTitle} closeHref={path}><CatalogForm key={previous||"new"} tab={tab} previous={previous} values={values} fields={config.fields} action={saveCatalogSample}/></Drawer>}
  </AppShell>;
}
