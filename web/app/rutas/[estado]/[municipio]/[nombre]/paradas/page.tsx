/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V04 · Pestaña Paradas (HU-05) con datos del gestor.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { StopsPanel } from "@/components/views/route-detail/stops-panel";
import { loadRouteStops } from "@/server/repositories/route-detail";
import { RouteFrame, loadRoutePage } from "../route-frame";
import type { RouteParams } from "../route-frame";

export const metadata: Metadata = { title: "Paradas de la ruta · RutasVenezuela" };

async function Content({ params }: { params: Promise<RouteParams> }) {
  const page = await loadRoutePage(params);
  const stops = await loadRouteStops(page.session, page.key);
  return (
    <RouteFrame page={page} active="paradas">
      <StopsPanel stops={stops} />
    </RouteFrame>
  );
}

export default function RouteStopsPage(props: { params: Promise<RouteParams> }) {
  return (
    <Suspense>
      <Content params={props.params} />
    </Suspense>
  );
}
