import type { Metadata } from "next";
import { Suspense } from "react";
import { PendingPanel } from "@/components/views/route-detail/pending-panel";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { RoutePreviewShell } from "../preview-shell";

// Muestra de V04, pestaña Seguridad (VA-4): la implementa Javier. Aquí solo
// reserva su lugar en el detalle de la ruta.

export const metadata: Metadata = { title: "Seguridad · Muestra" };

async function SafetyPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  return (
    <RoutePreviewShell active="seguridad" empty={firstValue(raw.vacio) === "1"}>
      <PendingPanel story="VA-4" owner="Javier" />
    </RoutePreviewShell>
  );
}

export default function SafetyPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <SafetyPreview searchParams={searchParams} />
    </Suspense>
  );
}
