import type { Metadata } from "next";
import { Suspense } from "react";
import { StopsPanel } from "@/components/views/route-detail/stops-panel";
import type { RawSearchParams } from "@/server/lists";
import { RoutePreviewShell, previewVariant } from "../preview-shell";
import { STOPS } from "../sample";

// Muestra de V04, pestaña Paradas (HU-05): una parada sin incidencias, una con aviso
// preliminar en un tramo conectado, una en vía cerrada y una con incidencia activa.

export const metadata: Metadata = { title: "Paradas de la ruta · Muestra" };

async function StopsPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const variant = previewVariant(raw);
  const empty = variant !== "datos";
  let stops = STOPS;
  if (empty) {
    stops = [];
  }
  return (
    <RoutePreviewShell active="paradas" variant={variant}>
      <StopsPanel stops={stops} />
    </RoutePreviewShell>
  );
}

export default function StopsPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <StopsPreview searchParams={searchParams} />
    </Suspense>
  );
}
