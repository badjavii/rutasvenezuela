/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V17 · Rutas fijas del administrador (HU-17 y HU-28) con datos del gestor.
 */
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { FixedRoutes } from "@/components/views/fixed-routes/fixed-routes";
import type { FixedRouteSummary } from "@/components/views/fixed-routes/fixed-routes";
import type { FixedRouteDraft } from "@/components/views/fixed-routes/fixed-route-editor";
import { deleteFixedRouteAction, saveFixedRouteAction } from "@/server/actions/fixed-routes";
import { requireViewSession } from "@/server/authenticated-view";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { loadFixedRoute, loadFixedRouteOptions, loadFixedRoutes } from "@/server/repositories/fixed-routes";

export const metadata: Metadata = { title: "Rutas fijas · RutasVenezuela" };

const BASE_PATH = "/admin/rutas";

// Valores de ck_ruta_turistica_nivel_dificultad.
const DIFFICULTIES = ["baja", "media", "alta"];

async function Content({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_administrador"]);
  const raw = await searchParams;
  const query = firstValue(raw.q).trim().slice(0, 100).toLowerCase();
  const routes = await loadFixedRoutes(session);
  const options = await loadFixedRouteOptions(session);
  function matches(route: FixedRouteSummary): boolean {
    return route.key.name.toLowerCase().includes(query);
  }
  let editing: FixedRouteDraft | null = null;
  const name = firstValue(raw.ruta);
  if (name !== "") {
    editing = await loadFixedRoute(session, { state: firstValue(raw.estado), municipality: firstValue(raw.municipio), name: name }, options);
    if (editing === null) {
      notFound();
    }
  }
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <FixedRoutes
        basePath={BASE_PATH}
        query={firstValue(raw.q).trim().slice(0, 100)}
        routes={routes.filter(matches)}
        editing={editing}
        elementOptions={options.elements}
        guideOptions={options.guides}
        difficulties={DIFFICULTIES}
        saveAction={saveFixedRouteAction}
        deleteAction={deleteFixedRouteAction}
      />
    </AppShell>
  );
}

export default function FixedRoutesPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content searchParams={searchParams} />
    </Suspense>
  );
}
