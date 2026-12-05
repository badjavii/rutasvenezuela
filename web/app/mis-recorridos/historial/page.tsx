/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V06 · Mis recorridos, pestaña Historial (HU-21, criterios 5 a 7) con datos del gestor.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { myTripsTabHref } from "@/components/views/my-trips/my-trips-header";
import { TripHistoryView } from "@/components/views/my-trips/my-trips-views";
import { routeHref } from "@/lib/route-links";
import { requireViewSession } from "@/server/authenticated-view";
import { listPage } from "@/server/list-page";
import { parseListParams } from "@/server/lists";
import type { ListConfig, RawSearchParams } from "@/server/lists";
import { loadMyTrips } from "@/server/repositories/trips";
import type { MyTrip } from "@/server/repositories/trips";

export const metadata: Metadata = { title: "Historial de recorridos · RutasVenezuela" };

const HISTORY_LIST: ListConfig = { sortable: ["id", "ruta", "inicio", "estado"], defaultSort: "inicio", pageSize: 10 };

function tripText(trip: MyTrip): string {
  return trip.route.name;
}

function tripSort(trip: MyTrip, column: string): string | number {
  if (column === "id") {
    return trip.id;
  }
  if (column === "ruta") {
    return trip.route.name;
  }
  if (column === "estado") {
    return trip.status ?? "en curso";
  }
  return trip.startedAt;
}

async function Content({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_visitante"]);
  const raw = await searchParams;
  let params = parseListParams(raw, HISTORY_LIST);
  // Por omisión, el más reciente primero.
  if (raw.dir === undefined) {
    params = { ...params, direction: "desc" };
  }
  const trips = await loadMyTrips(session);
  let active = 0;
  for (const trip of trips) {
    if (trip.status === null) {
      active++;
    }
  }
  const page = listPage(trips, params, tripText, tripSort);
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <TripHistoryView
        basePath="/mis-recorridos"
        historyPath={myTripsTabHref("/mis-recorridos", "historial")}
        counts={{ active: active, history: trips.length }}
        params={params}
        rows={page.rows}
        total={page.total}
        routeLink={routeHref}
      />
    </AppShell>
  );
}

export default function TripHistoryPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content searchParams={searchParams} />
    </Suspense>
  );
}
