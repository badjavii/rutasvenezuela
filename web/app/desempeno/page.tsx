/**
 * @file page.tsx
 * @author Valeria Loreto
 * @brief Reporte V20 de las experiencias de la cuenta autenticada.
 */
import { Suspense } from "react";
import { redirect } from "next/navigation";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { DataTable, type DataColumn, type DataRow } from "@/components/data-table/data-table";
import { listHref, pageCount } from "@/components/data-table/list-links";
import { formatBolivars, formatDate, formatNumber } from "@/lib/format";
import { requireViewSession } from "@/server/authenticated-view";
import { experiencePerformance, performanceLabels, type PerformanceRow } from "@/server/db/experience-performance";

export const metadata = { title: "Desempeño de experiencias · RutasVenezuela" };

function reportColumn([key, label]: [string, string]): DataColumn {
  if (key === "titulo") return { key, label, sortable: true, align: "left" };
  return { key, label, sortable: true, align: "right" };
}

function reportRow(item: PerformanceRow): DataRow {
  return {
    id: JSON.stringify([item.titulo, item.fecha_activacion]),
    cells: {
      titulo: <><strong className="block">{item.titulo}</strong>
        <span className="whitespace-nowrap text-xs text-muted">Desde el {formatDate(item.fecha_activacion)}</span></>,
      dias_restantes: formatNumber(item.dias_restantes),
      cupo_maximo: formatNumber(item.cupo_maximo),
      cupos_canjeados: formatNumber(item.cupos_canjeados),
      emitidas: formatNumber(item.emitidas),
      canjeadas: formatNumber(item.canjeadas),
      canceladas: formatNumber(item.canceladas),
      vencidas: formatNumber(item.vencidas),
      monto_abonado: <span className="whitespace-nowrap">{formatBolivars(item.monto_abonado)}</span>,
    },
  };
}

async function Report({ searchParams }: PageProps<"/desempeno">) {
  const session = await requireViewSession(["rol_comercio", "rol_guia"]);
  const { params, items, total } = await experiencePerformance(session, await searchParams);
  const lastPage = pageCount(total, params.limit);
  if (params.page > lastPage) redirect(listHref("/desempeno", params, { page: lastPage }));
  let emptyTitle = "Todavía no tienes experiencias";
  let emptyText = "Aquí aparecerán las experiencias que promuevas o dirijas.";
  if (params.query) {
    emptyTitle = "Sin resultados para esta búsqueda";
    emptyText = "Prueba con otra parte del título.";
  }
  return <AppShell role={session.role} user={{ name: "Mi cuenta" }}>
    <PageHeader title="Desempeño de experiencias"
      description="Los cupos canjeados cuentan personas. El total abonado excluye las credenciales canceladas." />
    <DataTable basePath="/desempeno" params={params} columns={Object.entries(performanceLabels).map(reportColumn)}
      rows={items.map(reportRow)} total={total} itemLabel="experiencias" searchPlaceholder="Buscar experiencia por título"
      emptyTitle={emptyTitle} emptyText={emptyText} />
  </AppShell>;
}

export default function PerformancePage(props: PageProps<"/desempeno">) {
  return <Suspense><Report {...props} /></Suspense>;
}
