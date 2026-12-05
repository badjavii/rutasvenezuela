/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V04 · Pestaña Tiempos reales (VA-1) con datos del gestor.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { routeTabHref } from "@/components/views/route-detail/route-detail";
import { TimingPanel } from "@/components/views/route-detail/timing-panel";
import type { RawSearchParams } from "@/server/lists";
import { loadRouteTiming } from "@/server/repositories/route-detail";
import { parseDateRange } from "@/server/routes/date-range";
import { RouteFrame, loadRoutePage } from "../route-frame";
import type { RouteParams } from "../route-frame";

export const metadata: Metadata = { title: "Tiempos reales · RutasVenezuela" };

async function Content({ params, searchParams }: { params: Promise<RouteParams>; searchParams: Promise<RawSearchParams> }) {
  const page = await loadRoutePage(params);
  const range = parseDateRange(await searchParams);
  const timing = await loadRouteTiming(page.session, page.key, range);
  return (
    <RouteFrame page={page} active="tiempos">
      <TimingPanel
        basePath={routeTabHref(page.basePath, "tiempos")}
        routeName={page.key.name}
        range={range}
        summary={timing.summary}
        landmarks={timing.landmarks}
      />
    </RouteFrame>
  );
}

export default function RouteTimingPage(props: { params: Promise<RouteParams>; searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content params={props.params} searchParams={props.searchParams} />
    </Suspense>
  );
}
