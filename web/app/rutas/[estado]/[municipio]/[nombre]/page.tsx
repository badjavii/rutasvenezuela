/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V04 · Detalle de ruta con datos del gestor; pestaña de entrada Servicios (HU-04).
 */
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import { PublishedRoute, publishedRouteKey } from "@/components/views/route-detail/published-route";
import { ServicesPanel } from "@/components/views/route-detail/services-panel";
import { routeHref } from "@/lib/route-links";
import { requireViewSession } from "@/server/authenticated-view";
import type { RawSearchParams } from "@/server/lists";
import { findRouteServices, loadRouteDetail } from "@/server/repositories/route-detail";
import { parseServiceFilters } from "@/server/routes/service-filters";

export const metadata: Metadata = { title: "Detalle de ruta · RutasVenezuela" };

type RouteParams = { estado: string; municipio: string; nombre: string };

// Una ruta que no existe y una ruta privada ajena responden igual: página no encontrada.
async function Content({ params, searchParams }: { params: Promise<RouteParams>; searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_visitante"]);
  const key = publishedRouteKey(await params);
  const detail = await loadRouteDetail(session, key);
  if (detail === null) {
    notFound();
  }
  const filters = parseServiceFilters(await searchParams);
  const services = await findRouteServices(session, key, filters);
  const basePath = routeHref(key);
  return (
    <PublishedRoute session={session} detail={detail} active="servicios">
      <ServicesPanel basePath={basePath} routeName={key.name} filters={filters} results={services} />
    </PublishedRoute>
  );
}

export default function RouteDetailPage(props: { params: Promise<RouteParams>; searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content params={props.params} searchParams={props.searchParams} />
    </Suspense>
  );
}
