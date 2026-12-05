/**
 * @file page.tsx
 * @author Valeria Loreto
 * @brief Listado y detalle de comercios en V18.
 */
import { Suspense } from "react";
import Link from "next/link";
import { redirect } from "next/navigation";
import { AppShell } from "@/components/layout/app-shell";
import { DataTable, type DataColumn, type DataRow } from "@/components/data-table/data-table";
import { listHref, pageCount } from "@/components/data-table/list-links";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import { Drawer } from "@/components/forms/drawer";
import { buttonClass } from "@/components/ui/button";
import { ActorsHeader } from "@/components/views/actors/actors-views";
import { MerchantForm } from "@/components/views/actors/merchant-form";
import { displayTime, merchantsPath, merchantFields, type Merchant, type MerchantSummary } from "@/lib/merchants";
import { groupSchedule, summarizeDays, type ScheduleRow } from "@/lib/schedule";
import { requireViewSession } from "@/server/authenticated-view";
import { submitMerchant, removeMerchant } from "@/server/actions/merchants";
import { listMerchants, findMerchant } from "@/server/db/merchants";

export const metadata = { title: "Comercios · RutasVenezuela" };
const columns: DataColumn[] = [
  { key: "rif_juridico", label: "RIF jurídico", sortable: true },
  { key: "razon_social", label: "Razón social", sortable: true },
  { key: "categoria_comercial", label: "Categoría", sortable: true },
  { key: "aforo", label: "Aforo", sortable: true }, { key: "acciones", label: "Acciones" },
];

function merchantRow(item: MerchantSummary): DataRow {
  return { id: String(item.id_cuenta), cells: {
    rif_juridico: item.rif_juridico, categoria_comercial: item.categoria_comercial, aforo: item.aforo,
    razon_social: <Link className="font-medium text-accent" href={merchantsPath+"?ver="+item.id_cuenta}>{item.razon_social}</Link>,
    acciones: <div className="flex items-center gap-2">
      <Link className={buttonClass("ghost")} href={merchantsPath+"?editar="+item.id_cuenta} aria-label={"Editar "+item.rif_juridico}>Editar</Link>
      <ConfirmDelete itemLabel={item.rif_juridico} description="Se eliminarán el comercio y su cuenta de acceso."
        triggerLabel={"Eliminar "+item.rif_juridico} action={removeMerchant.bind(null,item.id_cuenta)} fields={{}} /></div>,
  }};
}

function MerchantDetails({ merchant }: { merchant: Merchant }) {
  function detail([key,label]: typeof merchantFields[number]) {
    return <div key={key}><dt className="text-xs text-muted">{label}</dt><dd>{merchant[key]}</dd></div>;
  }
  function hours(row: ScheduleRow) {
    return <li key={row.opens+"-"+row.closes}>{summarizeDays(row.days)} · {displayTime(row.opens)}–{displayTime(row.closes)}</li>;
  }
  return <div className="grid gap-5 px-6 py-5">
    <dl className="grid gap-3 sm:grid-cols-2">{merchantFields.map(detail)}</dl>
    <div><h4 className="text-xs text-muted">Horario de atención</h4><ul>{groupSchedule(merchant.horarios ?? []).map(hours)}</ul></div>
  </div>;
}

async function Merchants({ searchParams }: PageProps<"/admin/actores/comercios">) {
  const session = await requireViewSession(["rol_administrador"]);
  const raw = await searchParams;
  const { params, total, items } = await listMerchants(session,raw);
  const pages = pageCount(total,params.limit);
  if (params.page>pages) redirect(listHref(merchantsPath,params,{ page: pages }));
  let drawer = null;
  const key = raw.editar ?? raw.ver;
  if (raw.registrar === "1") {
    drawer = <Drawer key="crear" title="Registrar comercio" closeHref={merchantsPath}><MerchantForm action={submitMerchant.bind(null,null)} /></Drawer>;
  } else if (key !== undefined) {
    const id = Number(key);
    let item;
    if (typeof key === "string" && Number.isInteger(id) && id>0 && id<=2147483647) item = await findMerchant(session,id);
    if (!item) drawer = <p role="status" className="mt-3 text-muted">Este comercio ya no está disponible.</p>;
    else if (raw.editar !== undefined) drawer = <Drawer key={"editar-"+id} title="Editar comercio" closeHref={merchantsPath}>
      <MerchantForm key={id} merchant={item} action={submitMerchant.bind(null,id)} /></Drawer>;
    else drawer = <Drawer key={"ver-"+id} title={item.razon_social} closeHref={merchantsPath}><MerchantDetails merchant={item} /></Drawer>;
  }
  let empty = "Todavía no hay comercios registrados";
  if (params.query) empty = "Sin comercios para esta búsqueda";
  return <AppShell role={session.role} user={{ name: "Mi cuenta" }}>
    <ActorsHeader basePath="/admin/actores" active="comercios" counts={{}}
      action={<Link href={merchantsPath+"?registrar=1"} className={buttonClass("primary")}>Registrar comercio</Link>} />
    <DataTable basePath={merchantsPath} params={params} rows={items.map(merchantRow)} columns={columns} total={total}
      itemLabel="comercios" searchPlaceholder="Buscar por RIF, razón social o categoría" emptyTitle={empty} />
    {drawer}
  </AppShell>;
}

export default function MerchantsPage(props: PageProps<"/admin/actores/comercios">) {
  return <Suspense><Merchants {...props} /></Suspense>;
}
