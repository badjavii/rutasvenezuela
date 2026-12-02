import type { Metadata } from "next";
import { connection } from "next/server";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { RouteFlowReport } from "@/components/views/route-flow/route-flow-report";
import type { RouteFlowRow } from "@/components/views/route-flow/route-flow-report";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { caracasDate, parseRouteFlowFilters } from "@/server/reports/route-flow-filters";
import type { RouteFlowFilters } from "@/server/reports/route-flow-filters";
import { StateSwitch } from "../state-switch";
import { BASE_PATH, COMPETENCE, INSTITUTION, ROWS } from "./sample";

// Muestra de V21 (RP-3). Los filtros de estado y municipio se aplican a los datos de
// ejemplo; las fechas solo se muestran, porque los conteos de ejemplo no cambian.
// ?vacio=1 muestra el reporte sin recorridos en el periodo.

export const metadata: Metadata = { title: "Afluencia por ruta · Muestra" };

function matches(row: RouteFlowRow, filters: RouteFlowFilters): boolean {
  if (filters.state !== "" && row.originState !== filters.state) {
    return false;
  }
  if (filters.municipality !== "" && row.originMunicipality !== filters.municipality) {
    return false;
  }
  return true;
}

async function RouteFlowPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const empty = firstValue(raw.vacio) === "1";
  await connection();
  const today = caracasDate(new Date());
  const filters = parseRouteFlowFilters(raw, COMPETENCE, today);
  const rows: RouteFlowRow[] = [];
  if (!empty) {
    for (const row of ROWS) {
      if (matches(row, filters)) {
        rows.push(row);
      }
    }
  }
  return (
    <>
      <StateSwitch
        states={[
          { label: "Con datos", href: BASE_PATH, active: !empty },
          { label: "Sin resultados", href: BASE_PATH + "?vacio=1", active: empty },
        ]}
      />
      <RouteFlowReport basePath={BASE_PATH} institution={INSTITUTION} competence={COMPETENCE} filters={filters} rows={rows} />
    </>
  );
}

export default function RouteFlowPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <AppShell role="rol_funcionario" user={{ name: "Funcionario de muestra", detail: "sin sesión" }}>
      <Suspense>
        <RouteFlowPreview searchParams={searchParams} />
      </Suspense>
    </AppShell>
  );
}
