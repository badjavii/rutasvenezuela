/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V21 · RP-3, afluencia y calidad percibida por ruta, con datos del gestor.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { RouteFlowReport } from "@/components/views/route-flow/route-flow-report";
import { requireViewSession } from "@/server/authenticated-view";
import type { RawSearchParams } from "@/server/lists";
import { caracasDate, parseRouteFlowFilters } from "@/server/reports/route-flow-filters";
import { loadRouteFlow, loadRouteFlowScope } from "@/server/repositories/route-flow";

export const metadata: Metadata = { title: "Afluencia por ruta · RutasVenezuela" };

const BASE_PATH = "/reportes/afluencia-por-ruta";

// El ente y sus funcionarios ven el mismo reporte: el gestor resuelve la institución de
// la sesión y limita las rutas a su competencia (criterio 5). Sin fechas, los últimos
// 90 días, como dice la definición de V21.
async function Content({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_ente", "rol_funcionario"]);
  const raw = await searchParams;
  const scope = await loadRouteFlowScope(session);
  const filters = parseRouteFlowFilters(raw, scope.competence, caracasDate(new Date()));
  const rows = await loadRouteFlow(session, filters);
  let institution = scope.institution;
  if (institution === "") {
    institution = "la institución";
  }
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <RouteFlowReport basePath={BASE_PATH} institution={institution} competence={scope.competence} filters={filters} rows={rows} />
    </AppShell>
  );
}

export default function RouteFlowPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content searchParams={searchParams} />
    </Suspense>
  );
}
