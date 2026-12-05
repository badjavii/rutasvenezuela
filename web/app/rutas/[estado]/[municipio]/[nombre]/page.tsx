/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V04 · Detalle de ruta con datos del gestor; pestaña de entrada Servicios (HU-04).
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { ServicesPanel } from "@/components/views/route-detail/services-panel";
import type { RawSearchParams } from "@/server/lists";
import { findRouteServices } from "@/server/repositories/route-detail";
import { parseServiceFilters } from "@/server/routes/service-filters";
import { RouteFrame, loadRoutePage } from "./route-frame";
import type { RouteParams } from "./route-frame";

export const metadata: Metadata = { title: "Detalle de ruta · RutasVenezuela" };

async function Content({ params, searchParams }: { params: Promise<RouteParams>; searchParams: Promise<RawSearchParams> }) {
  const page = await loadRoutePage(params);
  const filters = parseServiceFilters(await searchParams);
  const services = await findRouteServices(page.session, page.key, filters);
  return (
    <RouteFrame page={page} active="servicios">
      <ServicesPanel basePath={page.basePath} routeName={page.key.name} filters={filters} results={services} />
    </RouteFrame>
  );
}

export default function RouteDetailPage(props: { params: Promise<RouteParams>; searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content params={props.params} searchParams={props.searchParams} />
    </Suspense>
  );
}
