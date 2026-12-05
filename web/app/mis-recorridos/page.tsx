/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V06 · Mis recorridos, pestaña En curso (HU-21 y VA-2) con datos del gestor.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { ActiveTripsView } from "@/components/views/my-trips/my-trips-views";
import { TRAVEL_MODES } from "@/lib/catalog-values";
import { routeHref } from "@/lib/route-links";
import { finishTripAction, passLandmarkAction } from "@/server/actions/trips";
import { requireViewSession } from "@/server/authenticated-view";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { loadActiveTrips, loadMyTrips } from "@/server/repositories/trips";

export const metadata: Metadata = { title: "Mis recorridos · RutasVenezuela" };

// VA-2, criterio 2: en una ruta fija el visitante elige su modo de transporte para el
// desvío; mientras no elija, se usa «a pie», como en la vista aprobada.
async function Content({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_visitante"]);
  let mode = firstValue((await searchParams).modo);
  if (!TRAVEL_MODES.includes(mode)) {
    mode = "a pie";
  }
  const trips = await loadMyTrips(session);
  const active = await loadActiveTrips(session, trips, mode);
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <ActiveTripsView
        basePath="/mis-recorridos"
        counts={{ active: active.length, history: trips.length }}
        trips={active}
        exploreHref="/explorar"
        passAction={passLandmarkAction}
        finishAction={finishTripAction}
        routeLink={routeHref}
      />
    </AppShell>
  );
}

export default function MyTripsPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content searchParams={searchParams} />
    </Suspense>
  );
}
