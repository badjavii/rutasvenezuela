import type { Metadata } from "next";
import { Suspense } from "react";
import { TimingPanel } from "@/components/views/route-detail/timing-panel";
import type { RawSearchParams } from "@/server/lists";
import { parseDateRange } from "@/server/routes/date-range";
import { routeTabHref } from "@/components/views/route-detail/route-detail";
import { RoutePreviewShell, previewVariant } from "../preview-shell";
import { BASE_PATH, NO_TRIPS, OVERVIEW, TIMING, TIMING_SUMMARY } from "../sample";

// Muestra de V04, pestaña Tiempos reales (VA-1). Un rango que empieza después del
// 31/10/2026 no tiene recorridos (criterio 5).

export const metadata: Metadata = { title: "Tiempos reales · Muestra" };

async function TimingPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const variant = previewVariant(raw);
  const empty = variant !== "datos";
  const range = parseDateRange(raw);
  let summary = TIMING_SUMMARY;
  let landmarks = TIMING;
  if (empty || range.from > "2026-10-31") {
    summary = NO_TRIPS;
    landmarks = [];
  }
  return (
    <RoutePreviewShell active="tiempos" variant={variant}>
      <TimingPanel basePath={routeTabHref(BASE_PATH, "tiempos")} routeName={OVERVIEW.key.name} range={range} summary={summary} landmarks={landmarks} />
    </RoutePreviewShell>
  );
}

export default function TimingPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <TimingPreview searchParams={searchParams} />
    </Suspense>
  );
}
