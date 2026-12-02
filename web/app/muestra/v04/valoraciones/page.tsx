import type { Metadata } from "next";
import { Suspense } from "react";
import { PendingPanel } from "@/components/views/route-detail/pending-panel";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { RoutePreviewShell } from "../preview-shell";

// Muestra de V04, pestaña Valoraciones (HU-06): la implementa Valeria. Aquí solo
// reserva su lugar en el detalle de la ruta.

export const metadata: Metadata = { title: "Valoraciones · Muestra" };

async function ReviewsPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  return (
    <RoutePreviewShell active="valoraciones" empty={firstValue(raw.vacio) === "1"}>
      <PendingPanel story="HU-06" owner="Valeria" />
    </RoutePreviewShell>
  );
}

export default function ReviewsPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <ReviewsPreview searchParams={searchParams} />
    </Suspense>
  );
}
