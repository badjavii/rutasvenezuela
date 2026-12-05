/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V06 · Mis recorridos, pestaña En curso (HU-21) con datos del gestor.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { ActiveTripsView } from "@/components/views/my-trips/my-trips-views";
import { routeHref } from "@/lib/route-links";
import { finishTripAction, passLandmarkAction } from "@/server/actions/trips";
import { requireViewSession } from "@/server/authenticated-view";
import { loadActiveTrips, loadMyTrips } from "@/server/repositories/trips";

export const metadata: Metadata = { title: "Mis recorridos · RutasVenezuela" };

async function Content() {
  const session = await requireViewSession(["rol_visitante"]);
  const trips = await loadMyTrips(session);
  const active = await loadActiveTrips(session, trips);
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

export default function MyTripsPage() {
  return (
    <Suspense>
      <Content />
    </Suspense>
  );
}
