import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { TripHistoryView } from "@/components/views/my-trips/my-trips-views";
import type { TripHistoryRow } from "@/components/views/my-trips/my-trips-views";
import { myTripsTabHref } from "@/components/views/my-trips/my-trips-header";
import { parseListParams } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { samplePage } from "../../sample-page";
import { BASE_PATH, HISTORY, HISTORY_LIST, sampleRouteLink } from "../sample";

// Muestra de V06, pestaña Historial (HU-21, criterios 5 a 7): la Ruta Fundacional de
// Caracas aparece dos veces, una por cada recorrido.

export const metadata: Metadata = { title: "Historial de recorridos · Muestra" };

function tripText(row: TripHistoryRow): string {
  return row.route.name;
}

function tripSort(row: TripHistoryRow, column: string): string | number {
  if (column === "id") {
    return row.id;
  }
  if (column === "ruta") {
    return row.route.name;
  }
  if (column === "estado") {
    if (row.status === null) {
      return "en curso";
    }
    return row.status;
  }
  return row.startedAt;
}

async function HistoryPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  let params = parseListParams(raw, HISTORY_LIST);
  if (raw.dir === undefined) {
    params = { ...params, direction: "desc" };
  }
  const page = samplePage(HISTORY, params, tripText, tripSort);
  return (
    <TripHistoryView
      basePath={BASE_PATH}
      historyPath={myTripsTabHref(BASE_PATH, "historial")}
      counts={{ active: 1, history: HISTORY.length }}
      params={params}
      rows={page.rows}
      total={page.total}
      routeLink={sampleRouteLink}
    />
  );
}

export default function HistoryPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <AppShell role="rol_visitante" user={{ name: "Visitante de muestra", detail: "sin sesión" }}>
      <Suspense>
        <HistoryPreview searchParams={searchParams} />
      </Suspense>
    </AppShell>
  );
}
