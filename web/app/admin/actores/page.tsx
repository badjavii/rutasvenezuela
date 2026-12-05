/**
 * @file page.tsx
 * @author Valeria Loreto
 * @brief Listado de visitantes de V18 con búsqueda, orden, paginación y panel de edición.
 * @see specs/actors-commerce/actores-identidades/spec.md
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
import { VisitorForm } from "@/components/views/actors/visitor-form";
import { ActorsHeader } from "@/components/views/actors/actors-views";
import { visitorFields, type Visitor } from "@/lib/visitors";
import { requireViewSession } from "@/server/authenticated-view";
import { submitVisitor, removeVisitor } from "@/server/actions/visitors";
import { listVisitors, findVisitor } from "@/server/db/visitors";

const path = "/admin/actores";
export const metadata = { title: "Visitantes · RutasVenezuela" };
const columns: DataColumn[] = [
  { key: "cedula_pasaporte", label: "Cédula o pasaporte", sortable: true },
  { key: "nombres", label: "Nombres", sortable: true },
  { key: "apellidos", label: "Apellidos", sortable: true },
  { key: "pais_origen", label: "País de origen", sortable: true },
  { key: "acciones", label: "Acciones" },
];

function visitorRow(visitor: Visitor): DataRow {
  function detail([key,label]: typeof visitorFields[number]) {
    return <div key={key}><dt className="text-xs text-muted">{label}</dt><dd>{visitor[key]}</dd></div>;
  }
  return { id: String(visitor.id_cuenta), cells: {
    cedula_pasaporte: <details><summary className="cursor-pointer font-medium text-accent">{visitor.cedula_pasaporte}</summary>
      <dl className="mt-3 grid gap-2">{visitorFields.map(detail)}</dl></details>,
    nombres: visitor.nombres, apellidos: visitor.apellidos, pais_origen: visitor.pais_origen,
    acciones: <div className="flex items-center gap-2">
      <Link className={buttonClass("ghost")} href={path+"?editar="+visitor.id_cuenta}
        aria-label={"Editar "+visitor.cedula_pasaporte}>Editar</Link>
      <ConfirmDelete itemLabel={visitor.cedula_pasaporte} description="Se eliminarán los datos del visitante y su cuenta de acceso."
        triggerLabel={"Eliminar "+visitor.cedula_pasaporte} action={removeVisitor.bind(null,visitor.id_cuenta)} fields={{}} />
    </div>,
  }};
}

async function Visitors({ searchParams }: PageProps<"/admin/actores">) {
  const session = await requireViewSession(["rol_administrador"]);
  const raw = await searchParams;
  const { params, total, items } = await listVisitors(session,raw);
  const pages = pageCount(total,params.limit);
  if (params.page>pages) redirect(listHref(path,params,{ page: pages }));
  let drawer = null;
  if (raw.registrar === "1") {
    drawer = <Drawer title="Registrar visitante" closeHref={path}>
      <VisitorForm visitor={null} action={submitVisitor.bind(null,null)} /></Drawer>;
  } else if (raw.editar !== undefined) {
    const account = Number(raw.editar);
    let selected = null;
    if (typeof raw.editar === "string" && Number.isInteger(account) && account>0 && account<=2147483647) {
      selected = await findVisitor(session,account);
    }
    drawer = <p role="status" className="mt-3 text-muted">Este visitante ya no está disponible.</p>;
    if (selected) drawer = <Drawer title="Editar visitante" closeHref={path}>
      <VisitorForm key={account} visitor={selected} action={submitVisitor.bind(null,account)} /></Drawer>;
  }
  let empty = "Todavía no hay visitantes registrados";
  if (params.query) empty = "Sin visitantes para esta búsqueda";
  return <AppShell role={session.role} user={{ name: "Mi cuenta" }}>
    <ActorsHeader basePath={path} active="visitantes" counts={{}}
      action={<Link href={path+"?registrar=1"} className={buttonClass("primary")}>Registrar visitante</Link>} />
    <DataTable basePath={path} params={params} rows={items.map(visitorRow)} columns={columns} total={total}
      itemLabel="visitantes" searchPlaceholder="Buscar por documento, nombre o país" emptyTitle={empty} />
    {drawer}
  </AppShell>;
}

export default function VisitorsPage(props: PageProps<"/admin/actores">) {
  return <Suspense><Visitors {...props} /></Suspense>;
}
