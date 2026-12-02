import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { RoadsView } from "@/components/views/roads/roads-views";
import type { RoadRow } from "@/components/views/roads/roads-views";
import type { RoadDraft } from "@/components/views/roads/road-form";
import { decodeRoadKey, encodeRoadKey } from "@/lib/segment-key";
import { firstValue, parseListParams } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { deleteSampleRoad, saveSampleRoad } from "./actions";
import { samplePage } from "../sample-page";
import { COUNTS, ROADS, ROAD_LIST, TERRITORIES, roadDraft } from "./sample";

// Muestra de V16, pestaña Vías. Registrar «Av. Urdaneta» en Libertador o sin modos
// muestra los errores (HU-15.1, criterio 3); Av. Urdaneta y Av. Baralt tienen paradas y
// no ofrecen eliminar (HU-15.4).

export const metadata: Metadata = { title: "Vías · Muestra" };

function roadText(row: RoadRow): string {
  return row.key.name;
}

function roadSort(row: RoadRow, column: string): string | number {
  if (column === "tipo") {
    return row.type;
  }
  if (column === "estado") {
    return row.status;
  }
  if (column === "tramos") {
    return row.segments;
  }
  if (column === "paradas") {
    return row.stops;
  }
  return row.key.name;
}

function findDraft(value: string): RoadDraft | null {
  const key = decodeRoadKey(value);
  for (const row of ROADS) {
    if (key !== null && encodeRoadKey(row.key) === encodeRoadKey(key)) {
      return roadDraft(row);
    }
  }
  return null;
}

async function RoadsPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const params = parseListParams(raw, ROAD_LIST);
  const page = samplePage(ROADS, params, roadText, roadSort);
  let drawer: { road: RoadDraft | null } | null = null;
  if (firstValue(raw.registrar) === "1") {
    drawer = { road: null };
  }
  const editing = findDraft(firstValue(raw.editar));
  if (editing !== null) {
    drawer = { road: editing };
  }
  return (
    <RoadsView
      basePath="/muestra/v16"
      counts={COUNTS}
      params={params}
      rows={page.rows}
      total={page.total}
      drawer={drawer}
      territories={TERRITORIES}
      saveAction={saveSampleRoad}
      deleteAction={deleteSampleRoad}
    />
  );
}

export default function RoadsPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <AppShell role="rol_administrador" user={{ name: "Administrador de muestra", detail: "sin sesión" }}>
      <Suspense>
        <RoadsPreview searchParams={searchParams} />
      </Suspense>
    </AppShell>
  );
}
