import type { Metadata } from "next";
import { Suspense } from "react";
import { GuidesPanel } from "@/components/views/route-detail/guides-panel";
import { routeTabHref } from "@/components/views/route-detail/route-detail";
import { decodeGuideKey, encodeGuideKey } from "@/lib/guide-key";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { hireSampleGuide } from "../actions";
import { RoutePreviewShell, previewVariant } from "../preview-shell";
import { BASE_PATH, GUIDES, OVERVIEW } from "../sample";

// Muestra de V04, pestaña Guías (VA-3). «Contratar este guía» lo deja elegido en el
// formulario con ?guia=<clave>.

export const metadata: Metadata = { title: "Guías de la ruta · Muestra" };

async function GuidesPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const variant = previewVariant(raw);
  const empty = variant !== "datos";
  let guides = GUIDES;
  if (empty) {
    guides = [];
  }
  let selected = "";
  const chosen = decodeGuideKey(firstValue(raw.guia));
  if (chosen !== null) {
    selected = encodeGuideKey(chosen);
  }
  return (
    <RoutePreviewShell active="guias" variant={variant}>
      <GuidesPanel basePath={routeTabHref(BASE_PATH, "guias")} routeName={OVERVIEW.key.name} guides={guides} selected={selected} hireAction={hireSampleGuide} />
    </RoutePreviewShell>
  );
}

export default function GuidesPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <GuidesPreview searchParams={searchParams} />
    </Suspense>
  );
}
