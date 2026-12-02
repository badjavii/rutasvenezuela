import type { Metadata } from "next";
import { Suspense } from "react";
import { ServicesPanel } from "@/components/views/route-detail/services-panel";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { parseServiceFilters } from "@/server/routes/service-filters";
import { RoutePreviewShell } from "./preview-shell";
import { BASE_PATH, OVERVIEW, sampleServices } from "./sample";

// Muestra de V04, pestaña Servicios (HU-04). «Alquiler de equipos» no tiene comercios
// en la ruta (criterio 7).

export const metadata: Metadata = { title: "Detalle de ruta · Muestra" };

async function ServicesPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const empty = firstValue(raw.vacio) === "1";
  const filters = parseServiceFilters(raw);
  return (
    <RoutePreviewShell active="servicios" empty={empty}>
      <ServicesPanel basePath={BASE_PATH} routeName={OVERVIEW.key.name} filters={filters} results={sampleServices(filters, empty)} />
    </RoutePreviewShell>
  );
}

export default function ServicesPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <ServicesPreview searchParams={searchParams} />
    </Suspense>
  );
}
