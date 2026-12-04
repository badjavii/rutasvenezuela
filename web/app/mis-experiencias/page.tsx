import { Suspense } from "react";
import Link from "next/link";
import { redirect } from "next/navigation";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { EmptyState } from "@/components/ui/empty-state";
import { buttonClass } from "@/components/ui/button";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import { removeExperience } from "@/server/actions/experiences";
import { ExperienceEditor, ExperienceForm } from "@/components/views/experiences/experience-form";
import { currentSession } from "@/server/auth/cookie";
import { experienceOptions, listExperiences } from "@/server/db/experiences";
import { formatBolivars, formatDate } from "@/lib/format";
import type { Experience } from "@/lib/experiences";

export const metadata = { title: "Mis experiencias · RutasVenezuela" };

function stopName(stop: string[]) { return stop[3] + " · " + stop[2]; }
function experienceRow(item: Experience) {
  const edit = new URLSearchParams({ editar: item.titulo, fecha: item.fecha_activacion });
  return <tr key={JSON.stringify([item.titulo,item.fecha_activacion])} className="border-t border-line-2 align-top">
    <td className="px-4 py-4">
      <details><summary className="cursor-pointer font-semibold text-accent">{item.titulo}</summary>
        <div className="mt-3 space-y-1 text-sm text-ink-2">
          <p>{item.descripcion}</p><p>Promueve: {item.merchant}</p><p>Ruta: {item.route.join(" · ")}</p>
          {item.stops.length > 0 && <p>Hitos: {item.stops.map(stopName).join(", ")}</p>}
          {item.services.length > 0 && <p>Servicios: {item.services.join(", ")}</p>}
        </div>
      </details><small className="text-muted">{item.route[2]}</small>
    </td>
    <td className="py-4 pr-4 num">{formatDate(item.fecha_activacion)} – {formatDate(item.fecha_vencimiento)}</td>
    <td className="py-4 pr-4 num">{formatBolivars(item.precio_total)}</td>
    <td className="py-4 pr-4 num">{item.porcentaje_descuento}%</td>
    <td className="py-4 pr-4 num">{item.cupo_maximo}</td>
    <td className="py-4 pr-4">{item.codigo_promocional || "Sin código"}</td>
    <td className="py-4 pr-4">{item.guide.join(" · ")}</td>
    <td className="py-4 pr-4"><div className="flex items-center gap-2">
      <Link className={buttonClass("ghost")} aria-label={"Editar " + item.titulo} href={"/mis-experiencias?" + edit}>Editar</Link>
      <ConfirmDelete itemLabel={item.titulo} description="Se retirará de la lista de experiencias de esta ruta."
        action={removeExperience.bind(null, item.titulo, item.fecha_activacion)} fields={{}} />
    </div></td>
  </tr>;
}
function heading(text: string) { return <th key={text} className="px-2 py-3 font-medium first:pl-4" scope="col">{text}</th>; }

async function Contents({ searchParams }: PageProps<"/mis-experiencias">) {
  const session = await currentSession();
  if (!session) redirect("/entrar");
  if (session.role !== "rol_comercio" && session.role !== "rol_guia") redirect("/sin-permiso");
  const params = await searchParams;
  const items = await listExperiences(session);
  let drawer = null;
  if (params.nueva === "1") drawer = <ExperienceForm options={await experienceOptions(session)} />;
  if (params.editar !== undefined) {
    function matchesKey(item: Experience) { return item.titulo === params.editar && item.fecha_activacion === params.fecha; }
    const selected = items.find(matchesKey);
    if (selected) drawer = <ExperienceEditor key={JSON.stringify([selected.titulo, selected.fecha_activacion])} experience={selected} />;
    else drawer = <p role="status" className="mt-4 text-sm text-muted">La experiencia que querías editar ya no está disponible para tu cuenta.</p>;
  }
  return <AppShell role={session.role} user={{name: "Mi cuenta"}}>
    <PageHeader title="Mis experiencias" description="Consulta tus promociones y abre el título para ver lo que incluye cada una."
      action={<Link className={buttonClass("primary")} href="/mis-experiencias?nueva=1">Registrar experiencia</Link>} />
    <section className="mt-6 overflow-x-auto rounded-card border border-line bg-surface">
      {items.length === 0 && <EmptyState title="Todavía no tienes experiencias registradas" />}
      {items.length > 0 && <table className="w-full min-w-[780px] text-left text-sm">
        <thead className="text-xs text-muted"><tr>{["Experiencia","Vigencia","Precio total","Descuento","Cupo","Código","Guía","Acciones"].map(heading)}</tr></thead>
        <tbody>{items.map(experienceRow)}</tbody>
      </table>}
    </section>{drawer}
  </AppShell>;
}

export default function ExperiencesPage(props: PageProps<"/mis-experiencias">) {
  return <Suspense><Contents {...props} /></Suspense>;
}
