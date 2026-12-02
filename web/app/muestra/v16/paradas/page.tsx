import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { StopsView } from "@/components/views/roads/roads-views";
import type { StopRow } from "@/components/views/roads/roads-views";
import type { StopDraft } from "@/components/views/roads/stop-form";
import { firstValue, parseListParams } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { deleteSampleStop, saveSampleStop } from "../actions";
import { samplePage } from "../../sample-page";
import { ADEQUACY_LEVELS, COUNTS, LANDMARK_OPTIONS, ROAD_SEGMENTS, STOPS, STOP_LIST, URDANETA_STOP } from "../sample";

// Muestra de V16, pestaña Paradas. Registrar con el código MB-URD-03 o en Av. Baralt
// muestra los errores (HU-16.1); eliminar la Estación Capitolio muestra el bloqueo.

export const metadata: Metadata = { title: "Paradas · Muestra" };

function stopText(row: StopRow): string {
  return row.code + " " + row.name;
}

function stopSort(row: StopRow, column: string): string | number {
  if (column === "nombre") {
    return row.name;
  }
  if (column === "via") {
    return row.road;
  }
  if (column === "estado") {
    return row.status;
  }
  if (column === "tarifa") {
    return row.fare;
  }
  if (column === "frecuencia") {
    return row.frequency;
  }
  if (column === "aforo") {
    return row.capacity;
  }
  return row.code;
}

async function StopsPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const params = parseListParams(raw, STOP_LIST);
  const page = samplePage(STOPS, params, stopText, stopSort);
  let drawer: { stop: StopDraft | null } | null = null;
  if (firstValue(raw.registrar) === "1") {
    drawer = { stop: null };
  }
  if (firstValue(raw.editar) === URDANETA_STOP.code) {
    drawer = { stop: URDANETA_STOP };
  }
  return (
    <StopsView
      basePath="/muestra/v16"
      counts={COUNTS}
      params={params}
      rows={page.rows}
      total={page.total}
      drawer={drawer}
      roads={ROAD_SEGMENTS}
      adequacyLevels={ADEQUACY_LEVELS}
      landmarkOptions={LANDMARK_OPTIONS}
      saveAction={saveSampleStop}
      deleteAction={deleteSampleStop}
    />
  );
}

export default function StopsPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <AppShell role="rol_administrador" user={{ name: "Administrador de muestra", detail: "sin sesión" }}>
      <Suspense>
        <StopsPreview searchParams={searchParams} />
      </Suspense>
    </AppShell>
  );
}
