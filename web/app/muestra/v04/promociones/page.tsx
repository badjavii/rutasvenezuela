import type { Metadata } from "next";
import { Suspense } from "react";
import { PromotionsPanel } from "@/components/views/route-detail/promotions-panel";
import type { RoutePromotion } from "@/lib/experiences";
import type { RawSearchParams } from "@/server/lists";
import { RoutePreviewShell, previewVariant } from "../preview-shell";

const examples: RoutePromotion[] = [
  { titulo: "Caracas colonial", fecha_activacion: "2026-12-01", descripcion: "Visita guiada por el casco histórico.",
    precio_total: 150, porcentaje_descuento: 15, cupo_maximo: 6, codigo_promocional: "CASCO15" },
  { titulo: "Merienda en la plaza", fecha_activacion: "2026-12-01", descripcion: "Degustación al terminar el recorrido.",
    precio_total: 80, porcentaje_descuento: 10, cupo_maximo: 4, codigo_promocional: null },
];

export const metadata: Metadata = { title: "Promociones · Muestra" };

async function PromotionsPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const variant = previewVariant(raw);
  let promotions = examples;
  if (variant !== "datos") promotions = [];
  return (
    <RoutePreviewShell active="promociones" variant={variant}>
      <PromotionsPanel promotions={promotions} />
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
