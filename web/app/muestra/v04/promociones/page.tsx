import type { Metadata } from "next";
import { Suspense } from "react";
import { PendingPanel } from "../../pending-panel";
import type { RawSearchParams } from "@/server/lists";
import { RoutePreviewShell, previewVariant } from "../preview-shell";

// Muestra de V04, pestaña Promociones (HU-32): la implementa Valeria. Aquí solo
// reserva su lugar en el detalle de la ruta.

export const metadata: Metadata = { title: "Promociones · Muestra" };

async function PromotionsPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  return (
    <RoutePreviewShell active="promociones" variant={previewVariant(raw)}>
      <PendingPanel story="HU-32" owner="Valeria" />
    </RoutePreviewShell>
  );
}

export default function PromotionsPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <PromotionsPreview searchParams={searchParams} />
    </Suspense>
  );
}
