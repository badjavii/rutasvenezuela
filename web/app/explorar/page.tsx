/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V02 · Explorar rutas (HU-03) con datos del gestor.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { ExploreRoutes } from "@/components/views/explore-routes/explore-routes";
import { requireViewSession } from "@/server/authenticated-view";
import type { RawSearchParams } from "@/server/lists";
import { exploreRoutes, loadExploreCatalog } from "@/server/repositories/routes";
import { parseExploreFilters } from "@/server/routes/explore-filters";

export const metadata: Metadata = { title: "Explorar rutas · RutasVenezuela" };

// El filtro solo acepta valores del catálogo que devolvió el gestor; con el filtro
// incompleto no se consulta fn_listar_rutas.
async function Content({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_visitante"]);
  const catalog = await loadExploreCatalog(session);
  const filters = parseExploreFilters(await searchParams, catalog);
  const results = await exploreRoutes(session, filters);
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <ExploreRoutes basePath="/explorar" catalog={catalog} filters={filters} results={results} />
    </AppShell>
  );
}

export default function ExplorePage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content searchParams={searchParams} />
    </Suspense>
  );
}
