import { notFound } from "next/navigation";
import type { ReactNode } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { RouteDetail, type RouteTabId } from "./route-detail";
import type { Session } from "@/server/db/session";
import type { RouteDetailData } from "@/server/repositories/route-detail";
import { startTripAction } from "@/server/actions/trips";
import { routeHref, type RouteKey } from "@/lib/route-links";

export function publishedRouteKey(params: { estado: string; municipio: string; nombre: string }): RouteKey {
  try {
    const key = {
      state: decodeURIComponent(params.estado),
      municipality: decodeURIComponent(params.municipio),
      name: decodeURIComponent(params.nombre),
    };
    for (const value of [key.state, key.municipality, key.name]) {
      if (value.length === 0 || value.length > 100) notFound();
    }
    return key;
  } catch {
    notFound();
  }
}

/** Conserva el contexto de la ruta y la acción de iniciar recorrido en sus pestañas. */
export function PublishedRoute({ session, detail, active, children }: {
  session: Session;
  detail: RouteDetailData;
  active: RouteTabId;
  children: ReactNode;
}) {
  const { overview, steps, stops } = detail;
  const counts = { paradas: stops, valoraciones: overview.ratingCount, guias: overview.guides.length };
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <RouteDetail basePath={routeHref(overview.key)} exploreHref="/explorar"
        overview={overview} steps={steps} active={active} counts={counts} startAction={startTripAction}>
        {children}
      </RouteDetail>
    </AppShell>
  );
}
