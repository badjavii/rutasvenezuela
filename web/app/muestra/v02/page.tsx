import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { ExploreRoutes } from "@/components/views/explore-routes/explore-routes";
import type { ExploreResult } from "@/components/views/explore-routes/explore-routes";
import type { RawSearchParams } from "@/server/lists";
import { parseExploreFilters } from "@/server/routes/explore-filters";
import type { ExploreCatalog, ExploreFilters } from "@/server/routes/explore-filters";

// Muestra de V02 con datos de ejemplo. Solo la búsqueda «Histórico en Libertador» o
// «Histórico en el Distrito Capital» trae resultados; cualquier otra muestra el estado
// vacío (HU-03, criterio 4).

export const metadata: Metadata = { title: "Explorar rutas · Muestra" };

const CATALOG: ExploreCatalog = {
  categories: ["Histórico", "Religioso", "Museo", "Natural", "Mirador"],
  territories: [
    { state: "Distrito Capital", municipalities: ["Libertador"] },
    { state: "Miranda", municipalities: ["Baruta", "Chacao", "El Hatillo", "Sucre"] },
    { state: "Aragua", municipalities: ["Girardot"] },
    { state: "Mérida", municipalities: ["Libertador"] },
  ],
};

const SAMPLE: ExploreResult[] = [
  {
    key: { state: "Distrito Capital", municipality: "Libertador", name: "Paseo Los Próceres" },
    kind: "fija",
    origin: "Paseo Los Próceres",
    matchingLandmarks: 4,
    totalLandmarks: 6,
    durationMinutes: 120,
    difficulty: "Baja",
    rating: 4.7,
    evaluations: 211,
    creator: null,
  },
  {
    key: { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional de Caracas" },
    kind: "fija",
    origin: "Plaza Bolívar",
    matchingLandmarks: 4,
    totalLandmarks: 4,
    durationMinutes: 200,
    difficulty: "Baja",
    rating: 4.6,
    evaluations: 128,
    creator: null,
  },
  {
    key: { state: "Distrito Capital", municipality: "Libertador", name: "Altagracia y La Pastora a pie" },
    kind: "fija",
    origin: "Panteón Nacional",
    matchingLandmarks: 3,
    totalLandmarks: 7,
    durationMinutes: 165,
    difficulty: "Media",
    rating: 4.5,
    evaluations: 64,
    creator: null,
  },
  {
    key: { state: "Distrito Capital", municipality: "Libertador", name: "Caracas de los techos rojos" },
    kind: "dinámica",
    origin: "Casa Natal del Libertador",
    matchingLandmarks: 5,
    totalLandmarks: 6,
    durationMinutes: null,
    difficulty: null,
    rating: 4.1,
    evaluations: 37,
    creator: "Gustavo Peraza",
  },
];

function sampleResults(filters: ExploreFilters): ExploreResult[] {
  if (!filters.ready || filters.category !== "Histórico" || filters.state !== "Distrito Capital") {
    return [];
  }
  return SAMPLE;
}

async function ExplorePreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const filters = parseExploreFilters(await searchParams, CATALOG);
  return <ExploreRoutes basePath="/muestra/v02" catalog={CATALOG} filters={filters} results={sampleResults(filters)} />;
}

export default function ExplorePreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <AppShell role="rol_visitante" user={{ name: "Visitante de muestra", detail: "sin sesión" }}>
      <Suspense>
        <ExplorePreview searchParams={searchParams} />
      </Suspense>
    </AppShell>
  );
}
