/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V16 · Vías y paradas, pestaña Vías (HU-15) con datos del gestor.
 */
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import type { RoadDraft } from "@/components/views/roads/road-form";
import { RoadsView } from "@/components/views/roads/roads-views";
import type { RoadRow } from "@/components/views/roads/roads-views";
import { decodeRoadKey, encodeRoadKey } from "@/lib/segment-key";
import type { TerritoryOption } from "@/lib/territory";
import { deleteRoadAction, saveRoadAction } from "@/server/actions/roads";
import { requireViewSession } from "@/server/authenticated-view";
import { listPage } from "@/server/list-page";
import { firstValue, parseListParams } from "@/server/lists";
import type { ListConfig, RawSearchParams } from "@/server/lists";
import { loadRoadTerritories, loadRoads } from "@/server/repositories/roads";
import { roadCounts } from "./road-counts";

export const metadata: Metadata = { title: "Vías y paradas · RutasVenezuela" };

const BASE_PATH = "/admin/vias";
const ROAD_LIST: ListConfig = { sortable: ["nombre", "tipo", "estado", "tramos", "paradas"], defaultSort: "nombre", pageSize: 10 };

function roadText(row: RoadRow): string {
  return row.key.name + " " + row.key.municipality + " " + row.key.state;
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

function draftOf(rows: RoadRow[], value: string): RoadDraft | null {
  const key = decodeRoadKey(value);
  if (key === null) {
    return null;
  }
  for (const row of rows) {
    if (encodeRoadKey(row.key) === encodeRoadKey(key)) {
      return { key: row.key, type: row.type, modes: row.modes, terrain: row.terrain, status: row.status };
    }
  }
  return null;
}

async function Content({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_administrador"]);
  const raw = await searchParams;
  const params = parseListParams(raw, ROAD_LIST);
  const roads = await loadRoads(session);
  let drawer: { road: RoadDraft | null } | null = null;
  if (firstValue(raw.registrar) === "1") {
    drawer = { road: null };
  }
  const editing = firstValue(raw.editar);
  if (editing !== "") {
    const road = draftOf(roads, editing);
    if (road === null) {
      notFound();
    }
    drawer = { road: road };
  }
  // Los estados y municipios solo hacen falta con el formulario abierto.
  let territories: TerritoryOption[] = [];
  if (drawer !== null) {
    territories = await loadRoadTerritories(session);
  }
  const page = listPage(roads, params, roadText, roadSort);
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <RoadsView
        basePath={BASE_PATH}
        counts={roadCounts(roads)}
        params={params}
        rows={page.rows}
        total={page.total}
        drawer={drawer}
        territories={territories}
        saveAction={saveRoadAction}
        deleteAction={deleteRoadAction}
      />
    </AppShell>
  );
}

export default function RoadsPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content searchParams={searchParams} />
    </Suspense>
  );
}
