import { Suspense } from "react";
import Link from "next/link";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { redirect } from "next/navigation";
import { DataTable, type DataColumn, type DataRow } from "@/components/data-table/data-table";
import { listHref, pageCount } from "@/components/data-table/list-links";
import { experiencesPath, experienceLabels } from "@/server/experience-list";
import { buttonClass } from "@/components/ui/button";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import { removeExperience } from "@/server/actions/experiences";
import { ExperienceEditor, ExperienceForm } from "@/components/views/experiences/experience-form";
import { requireViewSession } from "@/server/authenticated-view";
import { experienceOptions, findExperience, listExperiences } from "@/server/db/experiences";
import { formatBolivars, formatDate } from "@/lib/format";
import type { Experience } from "@/lib/experiences";

export const metadata = { title: "Mis experiencias · RutasVenezuela" };

function stopName(stop: string[]) { return stop[3] + " · " + stop[2]; }
function sortableColumn([key, label]: [string, string]): DataColumn {
  return { key, label, sortable: true };
}
const columns: DataColumn[] = [...Object.entries(experienceLabels).map(sortableColumn), { key: "acciones", label: "Acciones" }];

function experienceRow(item: Experience, returnHref: string): DataRow {
  const edit = new URLSearchParams({ editar: item.titulo, fecha: item.fecha_activacion });
  return { id: JSON.stringify([item.titulo, item.fecha_activacion]), cells: {
    titulo: <>
      <details><summary className="cursor-pointer font-semibold text-accent">{item.titulo}</summary>
        <div className="mt-3 space-y-1 text-sm text-ink-2">
          <p>{item.descripcion}</p><p>Promueve: {item.merchant}</p><p>Ruta: {item.route.join(" · ")}</p>
          {item.stops.length > 0 && <p>Hitos: {item.stops.map(stopName).join(", ")}</p>}
          {item.services.length > 0 && <p>Servicios: {item.services.join(", ")}</p>}
        </div>
      </details><small className="text-muted">{item.route[2]}</small>
    </>,
    fecha_activacion: formatDate(item.fecha_activacion),
    fecha_vencimiento: formatDate(item.fecha_vencimiento),
    precio_total: formatBolivars(item.precio_total),
    porcentaje_descuento: item.porcentaje_descuento + "%",
    cupo_maximo: item.cupo_maximo,
    codigo_promocional: item.codigo_promocional || "Sin código",
    guide: item.guide.join(" · "),
    acciones: <div className="flex items-center gap-2">
      <Link className={buttonClass("ghost")} aria-label={"Editar " + item.titulo} href={returnHref + "&" + edit}>Editar</Link>
      <ConfirmDelete itemLabel={item.titulo} description="Se retirará de la lista de experiencias de esta ruta."
        action={removeExperience.bind(null, item.titulo, item.fecha_activacion)} fields={{}} />
    </div>,
  } };
}

async function Contents({ searchParams }: PageProps<"/mis-experiencias">) {
  const session = await requireViewSession(["rol_comercio", "rol_guia"]);
  const raw = await searchParams;
  const { items, params, total } = await listExperiences(session, raw);
  const last = pageCount(total, params.limit);
  if (params.page > last) redirect(listHref(experiencesPath, params, { page: last }));
  const returnHref = listHref(experiencesPath, params, {});
  const period = params.filters?.vigencia ?? "";
  let empty = "Todavía no tienes experiencias registradas";
  if (params.query || period) empty = "Sin experiencias para estos filtros";
  let drawer = null;
  if (raw.editar !== undefined) {
    let selected: Experience | undefined;
    if (typeof raw.editar === "string" && typeof raw.fecha === "string") {
      selected = await findExperience(session, raw.editar, raw.fecha);
    }
    if (selected) drawer = <ExperienceEditor key={JSON.stringify([selected.titulo, selected.fecha_activacion])}
      experience={selected} listHref={returnHref} />;
    else drawer = <p role="status" className="mt-4 text-sm text-muted">La experiencia que querías editar ya no está disponible para tu cuenta.</p>;
  } else if (raw.nueva === "1") {
    drawer = <ExperienceForm options={await experienceOptions(session)} listHref={returnHref} />;
  }
  function row(item: Experience) { return experienceRow(item, returnHref); }
  return <AppShell role={session.role} user={{name: "Mi cuenta"}}>
    <PageHeader title="Mis experiencias" description="Consulta tus promociones y abre el título para ver lo que incluye cada una."
      action={<Link className={buttonClass("primary")} href={returnHref + "&nueva=1"}>Registrar experiencia</Link>} />
    <DataTable basePath={experiencesPath} params={params} columns={columns} rows={items.map(row)}
      total={total} itemLabel="experiencias" emptyTitle={empty} searchPlaceholder="Buscar por título, ruta o código"
      filters={<>
        <select key={period} name="vigencia" aria-label="Vigencia" defaultValue={period}
          className="h-9 rounded-lg border border-line bg-surface px-2 text-sm">
          <option value="">Todas las vigencias</option>
          <option value="vigente">Vigentes</option>
          <option value="proxima">Próximas</option>
          <option value="vencida">Vencidas</option>
        </select>
        <button type="submit" className={buttonClass("ghost")}>Filtrar</button>
      </>} />
    {drawer}
  </AppShell>;
}

export default function ExperiencesPage(props: PageProps<"/mis-experiencias">) {
  return <Suspense><Contents {...props} /></Suspense>;
}
