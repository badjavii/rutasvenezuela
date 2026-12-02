import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { SegmentsView } from "@/components/views/roads/roads-views";
import type { SegmentData } from "@/components/views/roads/segment-row";
import { decodeRoadKey } from "@/lib/segment-key";
import type { RoadKey } from "@/lib/segment-key";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { addSampleSegment, deleteSampleSegment, saveSampleSegment } from "../actions";
import { COUNTS, ROADS, SEGMENT_OPTIONS, URDANETA, URDANETA_SEGMENTS } from "../sample";

// Muestra de V16, pestaña Tramos y conexiones. Solo Av. Urdaneta trae tramos; el
// tramo 3 tiene parada e incidencia y no ofrece eliminar (HU-35.4).

export const metadata: Metadata = { title: "Tramos y conexiones · Muestra" };

function roadKeyOf(row: { key: RoadKey }): RoadKey {
  return row.key;
}

async function SegmentsPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const selected = decodeRoadKey(firstValue(raw.via));
  let segments: SegmentData[] = [];
  if (selected !== null && selected.name === URDANETA.name) {
    segments = URDANETA_SEGMENTS;
  }
  return (
    <SegmentsView
      basePath="/muestra/v16"
      counts={COUNTS}
      roads={ROADS.map(roadKeyOf)}
      selected={selected}
      segments={segments}
      connectionOptions={SEGMENT_OPTIONS}
      addAction={addSampleSegment}
      saveAction={saveSampleSegment}
      deleteAction={deleteSampleSegment}
    />
  );
}

export default function SegmentsPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <AppShell role="rol_administrador" user={{ name: "Administrador de muestra", detail: "sin sesión" }}>
      <Suspense>
        <SegmentsPreview searchParams={searchParams} />
      </Suspense>
    </AppShell>
  );
}
