/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V16 · Vías y paradas, pestaña Tramos y conexiones (HU-35) con datos del gestor.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { SegmentsView } from "@/components/views/roads/roads-views";
import type { RoadRow } from "@/components/views/roads/roads-views";
import { decodeRoadKey, encodeRoadKey } from "@/lib/segment-key";
import type { RoadKey } from "@/lib/segment-key";
import { addSegmentAction, deleteSegmentAction, saveSegmentAction } from "@/server/actions/roads";
import { requireViewSession } from "@/server/authenticated-view";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { loadRoads, loadSegments } from "@/server/repositories/roads";
import { roadCounts } from "../road-counts";

export const metadata: Metadata = { title: "Tramos y conexiones · RutasVenezuela" };

function keyOf(row: RoadRow): RoadKey {
  return row.key;
}

async function Content({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_administrador"]);
  const raw = await searchParams;
  const rows = await loadRoads(session);
  const roads = rows.map(keyOf);
  // Solo se elige una vía que existe; otro valor deja el selector vacío.
  const wanted = decodeRoadKey(firstValue(raw.via));
  let selected: RoadKey | null = null;
  for (const road of roads) {
    if (wanted !== null && encodeRoadKey(road) === encodeRoadKey(wanted)) {
      selected = road;
    }
  }
  const tab = await loadSegments(session, roads, selected);
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <SegmentsView
        basePath="/admin/vias"
        counts={roadCounts(rows)}
        roads={roads}
        selected={selected}
        segments={tab.segments}
        connectionOptions={tab.options}
        addAction={addSegmentAction}
        saveAction={saveSegmentAction}
        deleteAction={deleteSegmentAction}
      />
    </AppShell>
  );
}

export default function SegmentsPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content searchParams={searchParams} />
    </Suspense>
  );
}
