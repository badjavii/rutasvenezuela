import Link from "next/link";
import type { ReactNode } from "react";
import { DataTable } from "@/components/data-table/data-table";
import type { DataColumn, DataRow } from "@/components/data-table/data-table";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import { Drawer } from "@/components/forms/drawer";
import type { PickerOption } from "@/components/forms/multi-picker";
import { Badge } from "@/components/ui/badge";
import type { BadgeTone } from "@/components/ui/badge";
import { buttonClass } from "@/components/ui/button";
import { EmptyState } from "@/components/ui/empty-state";
import { Icon } from "@/components/ui/icon";
import { PageHeader } from "@/components/ui/page-header";
import { sentenceCase } from "@/lib/catalog-values";
import { classNames } from "@/lib/class-names";
import { formatBolivars, formatNumber } from "@/lib/format";
import type { FormAction } from "@/lib/form-state";
import { encodeRoadKey } from "@/lib/segment-key";
import type { RoadKey } from "@/lib/segment-key";
import type { TerritoryOption } from "@/lib/territory";
import type { ListParams } from "@/server/lists";
import { AddSegment } from "./add-segment";
import { RoadForm } from "./road-form";
import type { RoadDraft } from "./road-form";
import { SegmentRow } from "./segment-row";
import type { SegmentData } from "./segment-row";
import { StopForm } from "./stop-form";
import type { RoadSegments, StopDraft } from "./stop-form";

// V16 · Vías y paradas (HU-15, HU-35 y HU-16), del administrador. Tres pestañas, cada
// una en su ruta: vías (tabla), tramos y conexiones de una vía, y paradas (tabla).
// Registrar y editar abren un panel lateral con ?registrar=1 o ?editar=<clave>.

export type RoadsTab = "vias" | "tramos" | "paradas";

const TABS: { tab: RoadsTab; label: string; path: string }[] = [
  { tab: "vias", label: "Vías", path: "" },
  { tab: "tramos", label: "Tramos y conexiones", path: "/tramos" },
  { tab: "paradas", label: "Paradas", path: "/paradas" },
];

export function roadsTabHref(basePath: string, tab: RoadsTab): string {
  for (const item of TABS) {
    if (item.tab === tab) {
      return basePath + item.path;
    }
  }
  return basePath;
}

function editHref(path: string, value: string): string {
  return path + "?" + new URLSearchParams({ editar: value }).toString();
}

function RoadsHeader({ basePath, active, counts, action }: { basePath: string; active: RoadsTab; counts: { roads: number; stops: number }; action: ReactNode }) {
  function renderTab(item: { tab: RoadsTab; label: string; path: string }) {
    const current = item.tab === active;
    let count = null;
    if (item.tab === "vias") {
      count = counts.roads;
    }
    if (item.tab === "paradas") {
      count = counts.stops;
    }
    return (
      <Link
        key={item.tab}
        href={basePath + item.path}
        aria-current={current}
        className={classNames(
          "-mb-px inline-flex items-center gap-1.5 border-b-2 px-1 pb-2.5 text-[13.5px] font-medium",
          current && "border-ink text-ink",
          !current && "border-transparent text-muted hover:text-ink",
        )}
      >
        {item.label}
        {count !== null && <span className="num rounded-full bg-track px-1.5 text-[11px] text-ink-2">{formatNumber(count)}</span>}
      </Link>
    );
  }
  return (
    <>
      <PageHeader title="Vías y paradas" description="La red física: vías, sus tramos y conexiones, y las paradas de transporte." action={action} />
      <nav aria-label="Secciones" className="mt-4 flex gap-5 border-b border-line">
        {TABS.map(renderTab)}
      </nav>
    </>
  );
}

function registerLink(path: string, label: string) {
  return (
    <Link href={path + "?registrar=1"} scroll={false} className={buttonClass("primary")}>
      <Icon name="plus" size={16} />
      {label}
    </Link>
  );
}

function BlockedDelete({ reason }: { reason: string }) {
  return (
    <span title={reason} className="grid h-8 w-8 cursor-not-allowed place-items-center rounded-lg text-faint">
      <Icon name="trash" size={16} />
      <span className="sr-only">No se puede eliminar: {reason}</span>
    </span>
  );
}

function EditLink({ href, label }: { href: string; label: string }) {
  return (
    <Link href={href} scroll={false} title="Editar" aria-label={"Editar " + label} className="grid h-8 w-8 place-items-center rounded-lg text-muted hover:bg-side hover:text-ink">
      <Icon name="pencil" size={16} />
    </Link>
  );
}

// ---------- Vías ----------

export interface RoadRow {
  key: RoadKey;
  type: string;
  modes: string[];
  terrain: string;
  status: string;
  segments: number;
  stops: number;
}

export interface RoadsViewProps {
  basePath: string;
  counts: { roads: number; stops: number };
  params: ListParams;
  rows: RoadRow[];
  total: number;
  drawer: { road: RoadDraft | null } | null;
  territories: TerritoryOption[];
  saveAction: FormAction;
  deleteAction: FormAction;
}

const ROAD_COLUMNS: DataColumn[] = [
  { key: "nombre", label: "Vía", sortable: true },
  { key: "tipo", label: "Tipo", sortable: true },
  { key: "modos", label: "Modos permitidos" },
  { key: "terreno", label: "Terreno" },
  { key: "estado", label: "Estado", sortable: true },
  { key: "tramos", label: "Tramos", sortable: true, align: "right" },
  { key: "paradas", label: "Paradas", sortable: true, align: "right" },
  { key: "acciones", label: "Acciones", align: "right" },
];

function roadStatusTone(status: string): BadgeTone {
  if (status === "habilitada") {
    return "ok";
  }
  return "warn";
}

export function RoadsView(props: RoadsViewProps) {
  const path = props.basePath;

  function renderMode(mode: string) {
    return (
      <Badge key={mode} tone="line">
        {sentenceCase(mode)}
      </Badge>
    );
  }

  function toRow(road: RoadRow): DataRow {
    const value = encodeRoadKey(road.key);
    let remove = <BlockedDelete reason="La vía tiene paradas asociadas." />;
    if (road.stops === 0) {
      remove = (
        <ConfirmDelete
          itemLabel={road.key.name}
          description="Se elimina la vía con sus tramos, sus conexiones y sus modos permitidos."
          action={props.deleteAction}
          fields={{ via: value }}
        />
      );
    }
    return {
      id: value,
      cells: {
        nombre: (
          <span className="font-medium">
            {road.key.name}
            <span className="block text-xs font-normal text-muted">
              {road.key.municipality}, {road.key.state}
            </span>
          </span>
        ),
        tipo: sentenceCase(road.type),
        modos: <span className="flex flex-wrap gap-1">{road.modes.map(renderMode)}</span>,
        terreno: <span className="text-[13px] text-muted">{road.terrain}</span>,
        estado: (
          <Badge tone={roadStatusTone(road.status)} dot>
            {sentenceCase(road.status)}
          </Badge>
        ),
        tramos: <span className="num">{road.segments}</span>,
        paradas: <span className="num">{road.stops}</span>,
        acciones: (
          <span className="flex justify-end gap-0.5">
            <EditLink href={editHref(path, value)} label={road.key.name} />
            {remove}
          </span>
        ),
      },
    };
  }

  let drawer = null;
  if (props.drawer !== null) {
    let title = "Registrar vía";
    if (props.drawer.road !== null) {
      title = "Editar " + props.drawer.road.key.name;
    }
    drawer = (
      <Drawer title={title} description="Después agrega sus tramos en «Tramos y conexiones»." closeHref={path}>
        <RoadForm action={props.saveAction} road={props.drawer.road} territories={props.territories} />
      </Drawer>
    );
  }

  return (
    <>
      <RoadsHeader basePath={props.basePath} active="vias" counts={props.counts} action={registerLink(path, "Registrar vía")} />
      <DataTable
        basePath={path}
        params={props.params}
        columns={ROAD_COLUMNS}
        rows={props.rows.map(toRow)}
        total={props.total}
        itemLabel="vías"
        searchPlaceholder="Buscar vía"
        emptyTitle="No hay vías con ese nombre"
        emptyText="Prueba con otra búsqueda o registra la vía."
      />
      {drawer}
    </>
  );
}

// ---------- Tramos y conexiones ----------

export interface SegmentsViewProps {
  basePath: string;
  counts: { roads: number; stops: number };
  roads: RoadKey[];
  selected: RoadKey | null;
  segments: SegmentData[];
  connectionOptions: PickerOption[];
  addAction: FormAction;
  saveAction: FormAction;
  deleteAction: FormAction;
}

export function SegmentsView(props: SegmentsViewProps) {
  const path = roadsTabHref(props.basePath, "tramos");
  let selectedValue = "";
  if (props.selected !== null) {
    selectedValue = encodeRoadKey(props.selected);
  }

  function renderRoad(road: RoadKey) {
    const value = encodeRoadKey(road);
    return (
      <option key={value} value={value}>
        {road.name} · {road.municipality}, {road.state}
      </option>
    );
  }

  function renderSegment(segment: SegmentData) {
    if (props.selected === null) {
      return null;
    }
    return (
      <SegmentRow
        key={segment.number}
        road={props.selected}
        segment={segment}
        connectionOptions={props.connectionOptions}
        saveAction={props.saveAction}
        deleteAction={props.deleteAction}
      />
    );
  }

  return (
    <>
      <RoadsHeader basePath={props.basePath} active="tramos" counts={props.counts} action={null} />
      <div className="mt-5 flex flex-wrap items-end justify-between gap-3">
        <form method="get" action={path} className="flex flex-wrap items-end gap-2">
          <label className="grid gap-1.5 text-[13px] font-medium text-ink-2">
            Vía
            <select name="via" defaultValue={selectedValue} className="h-9 w-72 max-w-full rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px]">
              <option value="">Elige una vía</option>
              {props.roads.map(renderRoad)}
            </select>
          </label>
          <button type="submit" className={buttonClass("ghost")}>
            Ver tramos
          </button>
        </form>
        {props.selected !== null && <AddSegment action={props.addAction} road={selectedValue} />}
      </div>
      <div className="mt-4 overflow-hidden rounded-[12px] border border-line bg-surface">
        {props.selected === null && <EmptyState title="Elige una vía">Verás sus tramos, con desniveles, escalinatas y conexiones.</EmptyState>}
        {props.selected !== null && props.segments.length === 0 && (
          <EmptyState title={props.selected.name + " todavía no tiene tramos"}>Agrega el primero con «Agregar tramo».</EmptyState>
        )}
        {props.selected !== null && props.segments.length > 0 && <ul>{props.segments.map(renderSegment)}</ul>}
      </div>
      <p className="mt-3 text-[12.5px] text-muted">
        Un tramo se puede conectar con tramos de otras vías. Un tramo con incidencias, paradas o hitos no se puede eliminar.
      </p>
    </>
  );
}

// ---------- Paradas ----------

export interface StopRow {
  code: string;
  name: string;
  modality: string;
  road: string;
  segment: number;
  status: string;
  fare: number;
  frequency: number;
  capacity: number;
}

export interface StopsViewProps {
  basePath: string;
  counts: { roads: number; stops: number };
  params: ListParams;
  rows: StopRow[];
  total: number;
  drawer: { stop: StopDraft | null } | null;
  roads: RoadSegments[];
  adequacyLevels: string[];
  landmarkOptions: PickerOption[];
  saveAction: FormAction;
  deleteAction: FormAction;
}

const STOP_COLUMNS: DataColumn[] = [
  { key: "codigo", label: "Código", sortable: true },
  { key: "nombre", label: "Parada", sortable: true },
  { key: "via", label: "Vía y tramo", sortable: true },
  { key: "estado", label: "Estado", sortable: true },
  { key: "tarifa", label: "Tarifa", sortable: true, align: "right" },
  { key: "frecuencia", label: "Frecuencia", sortable: true, align: "right" },
  { key: "aforo", label: "Aforo", sortable: true, align: "right" },
  { key: "acciones", label: "Acciones", align: "right" },
];

function stopStatusTone(status: string): BadgeTone {
  if (status === "activa") {
    return "ok";
  }
  if (status === "en mantenimiento") {
    return "warn";
  }
  return "neutral";
}

export function StopsView(props: StopsViewProps) {
  const path = roadsTabHref(props.basePath, "paradas");

  function toRow(stop: StopRow): DataRow {
    return {
      id: stop.code,
      cells: {
        codigo: <span className="num">{stop.code}</span>,
        nombre: (
          <span className="font-medium">
            {stop.name}
            <span className="block text-xs font-normal text-muted">{sentenceCase(stop.modality)}</span>
          </span>
        ),
        via: (
          <span>
            {stop.road} · tramo {stop.segment}
          </span>
        ),
        estado: (
          <Badge tone={stopStatusTone(stop.status)} dot>
            {sentenceCase(stop.status)}
          </Badge>
        ),
        tarifa: <span className="num">{formatBolivars(stop.fare)}</span>,
        frecuencia: <span className="num">{stop.frequency} min</span>,
        aforo: <span className="num">{formatNumber(stop.capacity)}</span>,
        acciones: (
          <span className="flex justify-end gap-0.5">
            <EditLink href={editHref(path, stop.code)} label={stop.name} />
            <ConfirmDelete
              itemLabel={stop.name}
              description="Se elimina la parada con su horario, su equipamiento, su ubicación y sus hitos cercanos. Si una ruta la usa, no se puede eliminar."
              action={props.deleteAction}
              fields={{ parada: stop.code }}
            />
          </span>
        ),
      },
    };
  }

  let drawer = null;
  if (props.drawer !== null) {
    let title = "Registrar parada";
    if (props.drawer.stop !== null) {
      title = "Editar " + props.drawer.stop.name;
    }
    drawer = (
      <Drawer title={title} description="Toda parada se asocia a un tramo de una vía habilitada." closeHref={path}>
        <StopForm
          action={props.saveAction}
          stop={props.drawer.stop}
          roads={props.roads}
          adequacyLevels={props.adequacyLevels}
          landmarkOptions={props.landmarkOptions}
        />
      </Drawer>
    );
  }

  return (
    <>
      <RoadsHeader basePath={props.basePath} active="paradas" counts={props.counts} action={registerLink(path, "Registrar parada")} />
      <DataTable
        basePath={path}
        params={props.params}
        columns={STOP_COLUMNS}
        rows={props.rows.map(toRow)}
        total={props.total}
        itemLabel="paradas"
        searchPlaceholder="Buscar por código o nombre"
        emptyTitle="No hay paradas con ese código o nombre"
        emptyText="Prueba con otra búsqueda o registra la parada."
      />
      {drawer}
    </>
  );
}
