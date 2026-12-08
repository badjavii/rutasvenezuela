/**
 * @file page.tsx
 * @author Valeria Loreto
 * @brief Pestaña de funcionarios de V18 con acceso administrativo y filtro institucional.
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
import { OfficialForm } from "@/components/views/actors/official-form";
import { ActorsHeader } from "@/components/views/actors/actors-views";
import { officialsPath, type InstitutionOption, type Official } from "@/lib/officials";
import { requireViewSession } from "@/server/authenticated-view";
import { submitOfficial, removeOfficial } from "@/server/actions/officials";
import { officialsPage, findOfficial } from "@/server/db/officials";

export const metadata = { title: "Funcionarios · RutasVenezuela" };
const columns: DataColumn[] = [
  { key: "cedula_funcionario", label: "Cédula", sortable: true },
  { key: "nombre_funcionario", label: "Nombre", sortable: true },
  { key: "cargo", label: "Cargo", sortable: true },
  { key: "denominacion", label: "Institución", sortable: true },
  { key: "acciones", label: "Acciones" },
];

function officialRow(item: Official): DataRow {
  return { id: String(item.id_cuenta), cells: {
    cedula_funcionario: item.cedula_funcionario, nombre_funcionario: item.nombre_funcionario,
    cargo: item.cargo, denominacion: <>{item.denominacion}<small className="block text-muted">{item.rif_institucional}</small></>,
    acciones: <div className="flex items-center gap-2">
      <Link className={buttonClass("ghost")} href={officialsPath+"?editar="+item.id_cuenta}
        aria-label={"Editar "+item.cedula_funcionario}>Editar</Link>
      <ConfirmDelete itemLabel={item.cedula_funcionario} description="Se eliminarán el funcionario y su cuenta de acceso."
        action={removeOfficial.bind(null,item.id_cuenta)} fields={{}} />
    </div>,
  }};
}

function institutionOption(item: InstitutionOption) {
  return <option key={item.rif_institucional} value={item.rif_institucional}>{item.denominacion}</option>;
}

async function Officials({ searchParams }: PageProps<"/admin/actores/funcionarios">) {
  const session = await requireViewSession(["rol_administrador"]);
  const raw = await searchParams;
  const { params, total, items, institutions, institution } = await officialsPage(session,raw);
  const pages = pageCount(total,params.limit);
  if (params.page>pages) redirect(listHref(officialsPath,params,{ page: pages }));
  let drawer = null;
  if (raw.registrar === "1") {
    drawer = <Drawer title="Registrar funcionario" closeHref={officialsPath}>
      <OfficialForm institutions={institutions} action={submitOfficial.bind(null,null)} /></Drawer>;
  } else if (raw.editar !== undefined) {
    const id = Number(raw.editar);
    let selected;
    if (typeof raw.editar === "string" && Number.isInteger(id) && id>0 && id<=2147483647) selected = await findOfficial(session,id);
    drawer = <p role="status" className="mt-3 text-muted">Este funcionario ya no está disponible.</p>;
    if (selected) drawer = <Drawer title="Editar funcionario" closeHref={officialsPath}>
      <OfficialForm key={id} official={selected} institutions={institutions} action={submitOfficial.bind(null,id)} /></Drawer>;
  }
  let empty = "Todavía no hay funcionarios registrados";
  if (institution || params.query) empty = "Sin funcionarios para esta búsqueda";
  return <AppShell role={session.role} user={{ name: "Mi cuenta" }}>
    <ActorsHeader basePath="/admin/actores" active="funcionarios" counts={{}} action={<Link href={officialsPath+"?registrar=1"} className={buttonClass("primary")}>Registrar funcionario</Link>} />
    <DataTable basePath={officialsPath} params={params} rows={items.map(officialRow)} columns={columns} total={total}
      itemLabel="funcionarios" searchPlaceholder="Buscar por cédula, nombre o cargo" emptyTitle={empty}
      filters={<><select key={institution} aria-label="Filtrar por institución" name="institucion" defaultValue={institution}
        className="h-9 rounded-lg border border-line bg-surface px-2 text-sm">
        <option value="">Todas las instituciones</option>{institutions.map(institutionOption)}</select>
        <button type="submit" className={buttonClass("ghost")}>Filtrar</button></>} />
    {drawer}
  </AppShell>;
}

export default function OfficialsScreen(props: PageProps<"/admin/actores/funcionarios">) {
  return <Suspense><Officials {...props} /></Suspense>;
}
