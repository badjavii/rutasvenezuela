/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V04 · Pestaña Guías (VA-3): guías adscritos de una ruta fija y contratación.
 */
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import { routeTabHref } from "@/components/views/route-detail/route-detail";
import { GuidesPanel } from "@/components/views/route-detail/guides-panel";
import { decodeGuideKey, encodeGuideKey } from "@/lib/guide-key";
import { hireGuideAction } from "@/server/actions/guides";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { loadRouteGuides } from "@/server/repositories/route-detail";
import { RouteFrame, loadRoutePage } from "../route-frame";
import type { RouteParams } from "../route-frame";

export const metadata: Metadata = { title: "Guías de la ruta · RutasVenezuela" };

// Solo las rutas fijas tienen guías adscritos (HU-28); en una dinámica la pestaña no existe.
async function Content({ params, searchParams }: { params: Promise<RouteParams>; searchParams: Promise<RawSearchParams> }) {
  const page = await loadRoutePage(params);
  if (page.detail.overview.kind !== "fija") {
    notFound();
  }
  const guides = await loadRouteGuides(page.session, page.key);
  let selected = "";
  const chosen = decodeGuideKey(firstValue((await searchParams).guia));
  if (chosen !== null) {
    selected = encodeGuideKey(chosen);
  }
  const hire = hireGuideAction.bind(null, page.key.state, page.key.municipality, page.key.name);
  return (
    <RouteFrame page={page} active="guias">
      <GuidesPanel basePath={routeTabHref(page.basePath, "guias")} routeName={page.key.name} guides={guides} selected={selected} hireAction={hire} />
    </RouteFrame>
  );
}

export default function RouteGuidesPage(props: { params: Promise<RouteParams>; searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content params={props.params} searchParams={props.searchParams} />
    </Suspense>
  );
}
