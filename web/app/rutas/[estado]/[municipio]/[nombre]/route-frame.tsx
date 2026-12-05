/**
 * @file route-frame.tsx
 * @author Sebastián Armas
 * @brief Marco común de las pestañas de V04: sesión, clave, cabecera y secuencia.
 */
import { notFound } from "next/navigation";
import type { ReactNode } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { RouteDetail } from "@/components/views/route-detail/route-detail";
import type { RouteTabId } from "@/components/views/route-detail/route-detail";
import { publishedRouteKey } from "@/components/views/route-detail/published-route";
import type { RouteKey } from "@/lib/route-links";
import { routeHref } from "@/lib/route-links";
import { startTripAction } from "@/server/actions/trips";
import { requireViewSession } from "@/server/authenticated-view";
import type { Session } from "@/server/db/session";
import { loadRouteDetail } from "@/server/repositories/route-detail";
import type { RouteDetailData } from "@/server/repositories/route-detail";

export type RouteParams = { estado: string; municipio: string; nombre: string };

export interface RoutePage {
  session: Session;
  key: RouteKey;
  basePath: string;
  detail: RouteDetailData;
}

/**
 * Exige una sesión de visitante y lee la ruta. Una ruta que no existe y una privada
 * ajena responden igual: página no encontrada.
 */
export async function loadRoutePage(params: Promise<RouteParams>): Promise<RoutePage> {
  const session = await requireViewSession(["rol_visitante"]);
  const key = publishedRouteKey(await params);
  for (const value of [key.state, key.municipality, key.name]) {
    if (value.length === 0 || value.length > 100) {
      notFound();
    }
  }
  const detail = await loadRouteDetail(session, key);
  if (detail === null) {
    notFound();
  }
  return { session: session, key: key, basePath: routeHref(key), detail: detail };
}

export function RouteFrame({ page, active, children }: { page: RoutePage; active: RouteTabId; children: ReactNode }) {
  const overview = page.detail.overview;
  const counts = { paradas: page.detail.stops, valoraciones: overview.ratingCount, guias: overview.guides.length };
  return (
    <AppShell role={page.session.role} user={{ name: "Cuenta " + page.session.accountId }}>
      <RouteDetail
        basePath={page.basePath}
        exploreHref="/explorar"
        overview={overview}
        steps={page.detail.steps}
        active={active}
        counts={counts}
        startAction={startTripAction}
      >
        {children}
      </RouteDetail>
    </AppShell>
  );
}
