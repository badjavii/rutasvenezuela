/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V07 · Mis rutas del visitante (HU-25) con datos del gestor.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { MyRoutes } from "@/components/views/my-routes/my-routes";
import type { DynamicRouteDraft } from "@/components/views/my-routes/route-editor";
import { deleteMyRouteAction, saveMyRouteAction } from "@/server/actions/my-routes";
import { requireViewSession } from "@/server/authenticated-view";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { loadMyLandmarkOptions, loadMyRoute, loadMyRoutes } from "@/server/repositories/my-routes";

export const metadata: Metadata = { title: "Mis rutas · RutasVenezuela" };

const BASE_PATH = "/mis-rutas";

// Valores de ck_ruta_turistica_nivel_dificultad.
const DIFFICULTIES = ["baja", "media", "alta"];

// Una ruta que no es del visitante, o que acaba de eliminar, abre el editor vacío: el
// gestor responde igual a una ruta ajena que a una que no existe.
async function Content({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_visitante"]);
  const raw = await searchParams;
  const routes = await loadMyRoutes(session);
  const options = await loadMyLandmarkOptions(session);
  let editing: DynamicRouteDraft | null = null;
  const name = firstValue(raw.ruta);
  if (name !== "") {
    editing = await loadMyRoute(session, { state: firstValue(raw.estado), municipality: firstValue(raw.municipio), name: name }, options);
  }
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <MyRoutes
        basePath={BASE_PATH}
        routes={routes}
        editing={editing}
        landmarkOptions={options}
        difficulties={DIFFICULTIES}
        saveAction={saveMyRouteAction}
        deleteAction={deleteMyRouteAction}
      />
    </AppShell>
  );
}

export default function MyRoutesPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content searchParams={searchParams} />
    </Suspense>
  );
}
