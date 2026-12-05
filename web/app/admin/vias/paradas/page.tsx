/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V16 · Vías y paradas, pestaña Paradas (HU-16) con datos del gestor.
 */
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { StopsView } from "@/components/views/roads/roads-views";
import type { StopRow } from "@/components/views/roads/roads-views";
import type { StopDraft } from "@/components/views/roads/stop-form";
import { deleteStopAction, saveStopAction } from "@/server/actions/stops";
import { requireViewSession } from "@/server/authenticated-view";
import { listPage } from "@/server/list-page";
import { firstValue, parseListParams } from "@/server/lists";
import type { ListConfig, RawSearchParams } from "@/server/lists";
import { loadRoads } from "@/server/repositories/roads";
import { loadStop, loadStopOptions, loadStops } from "@/server/repositories/stops";
import type { StopOptions } from "@/server/repositories/stops";
import { roadCounts } from "../road-counts";

export const metadata: Metadata = { title: "Paradas · RutasVenezuela" };

const STOP_LIST: ListConfig = { sortable: ["codigo", "nombre", "via", "estado", "tarifa", "frecuencia", "aforo"], defaultSort: "codigo", pageSize: 10 };
// Valores de ck_parada_transporte_nivel_adecuacion.
const ADEQUACY_LEVELS = ["baja", "media", "alta"];

function stopText(row: StopRow): string {
  return row.code + " " + row.name;
}

function stopSort(row: StopRow, column: string): string | number {
  if (column === "nombre") {
    return row.name;
  }
  if (column === "via") {
    return row.road + " " + row.segment;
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

async function Content({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_administrador"]);
  const raw = await searchParams;
  const params = parseListParams(raw, STOP_LIST);
  const stops = await loadStops(session);
  const roads = await loadRoads(session);
  let drawer: { stop: StopDraft | null } | null = null;
  if (firstValue(raw.registrar) === "1") {
    drawer = { stop: null };
  }
  const editing = firstValue(raw.editar).slice(0, 30);
  if (editing !== "") {
    const stop = await loadStop(session, editing);
    if (stop === null) {
      notFound();
    }
    drawer = { stop: stop };
  }
  // Las vías, los tramos y los hitos solo hacen falta con el formulario abierto.
  let options: StopOptions = { roads: [], landmarks: [] };
  if (drawer !== null) {
    options = await loadStopOptions(session);
  }
  const page = listPage(stops, params, stopText, stopSort);
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <StopsView
        basePath="/admin/vias"
        counts={roadCounts(roads)}
        params={params}
        rows={page.rows}
        total={page.total}
        drawer={drawer}
        roads={options.roads}
        adequacyLevels={ADEQUACY_LEVELS}
        landmarkOptions={options.landmarks}
        saveAction={saveStopAction}
        deleteAction={deleteStopAction}
      />
    </AppShell>
  );
}

export default function StopsPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content searchParams={searchParams} />
    </Suspense>
  );
}
