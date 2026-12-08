import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { ActiveTripsView } from "@/components/views/my-trips/my-trips-views";
import { TRAVEL_MODES } from "@/lib/catalog-values";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { StateSwitch } from "../state-switch";
import { finishSampleTrip, passSampleLandmark } from "./actions";
import { BASE_PATH, HISTORY, sampleActiveTrips, sampleRouteLink } from "./sample";
import type { TripPreviewState } from "./sample";

// Muestra de V06, pestaña En curso (HU-21 y VA-2). Estados: desvío propuesto, aviso
// preliminar, sin desvío y sin recorridos. «Terminar recorrido» muestra el rechazo de
// completar sin pasar por todos los hitos (RR-115).

export const metadata: Metadata = { title: "Mis recorridos · Muestra" };

const STATES: { value: TripPreviewState; label: string }[] = [
  { value: "desvio", label: "Con desvío" },
  { value: "preliminar", label: "Aviso preliminar" },
  { value: "sindesvio", label: "Sin desvío" },
  { value: "ninguno", label: "Sin recorridos" },
];

function parseState(value: string): TripPreviewState {
  for (const state of STATES) {
    if (state.value === value) {
      return state.value;
    }
  }
  return "desvio";
}

async function ActiveTripsPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const state = parseState(firstValue(raw.estado));
  let mode = firstValue(raw.modo);
  if (!TRAVEL_MODES.includes(mode)) {
    mode = "a pie";
  }
  const trips = sampleActiveTrips(state, mode);

  function toSwitch(item: { value: TripPreviewState; label: string }) {
    return { label: item.label, href: BASE_PATH + "?estado=" + item.value, active: item.value === state };
  }

  return (
    <>
      <StateSwitch states={STATES.map(toSwitch)} />
      <ActiveTripsView
        basePath={BASE_PATH}
        keep={{ estado: state }}
        counts={{ active: trips.length, history: HISTORY.length }}
        trips={trips}
        exploreHref="/muestra/v02"
        passAction={passSampleLandmark}
        finishAction={finishSampleTrip}
        routeLink={sampleRouteLink}
      />
    </>
  );
}

export default function ActiveTripsPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <AppShell role="rol_visitante" user={{ name: "Visitante de muestra", detail: "sin sesión" }}>
      <Suspense>
        <ActiveTripsPreview searchParams={searchParams} />
      </Suspense>
    </AppShell>
  );
}
