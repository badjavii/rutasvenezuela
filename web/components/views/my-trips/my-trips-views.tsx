import Link from "next/link";
import { DataTable } from "@/components/data-table/data-table";
import type { DataColumn, DataRow } from "@/components/data-table/data-table";
import { Badge } from "@/components/ui/badge";
import type { BadgeTone } from "@/components/ui/badge";
import { buttonClass } from "@/components/ui/button";
import { EmptyState } from "@/components/ui/empty-state";
import { Icon } from "@/components/ui/icon";
import { classNames } from "@/lib/class-names";
import { formatDate, formatDateTime, formatNumber } from "@/lib/format";
import type { FormAction } from "@/lib/form-state";
import type { RouteKey } from "@/lib/route-links";
import type { ListParams } from "@/server/lists";
import { DetourCard } from "./detour-card";
import type { TripDetour } from "./detour-card";
import { MyTripsHeader } from "./my-trips-header";
import { TripProgress } from "./trip-progress";
import type { TripLandmark } from "./trip-progress";

// V06 · Mis recorridos: En curso (HU-21, criterios 1, 3 y 4, y VA-2) e Historial
// (HU-21, criterios 5 a 7). Iniciar un recorrido se hace desde el detalle de la ruta
// (V04); aquí llegan los que están en curso.

export interface ActiveTrip {
  id: number;
  route: RouteKey;
  routeKind: "fija" | "dinámica";
  visitor: string;
  startedAt: string;
  elapsedSeconds: number;
  landmarks: TripLandmark[];
  previousTripDate: string | null;
  detours: TripDetour[];
}

export interface ActiveTripsProps {
  basePath: string;
  counts: { active: number; history: number };
  trips: ActiveTrip[];
  exploreHref: string;
  passAction: FormAction;
  finishAction: FormAction;
  routeLink: (key: RouteKey) => string;
  keep?: Record<string, string>;
}

function kindText(kind: "fija" | "dinámica"): string {
  if (kind === "fija") {
    return "fija";
  }
  return "dinámica";
}

function RegistryCard({ trip }: { trip: ActiveTrip }) {
  return (
    <aside className="grid content-start gap-3 rounded-[12px] border border-line bg-surface px-5 py-4">
      <h3 className="text-[14.5px] font-semibold">Cómo se registra</h3>
      <dl className="grid grid-cols-[7.5rem_minmax(0,1fr)] gap-x-3 gap-y-1.5 text-[13px]">
        <dt className="text-muted">Identificador</dt>
        <dd className="num">n.º {trip.id}</dd>
        <dt className="text-muted">Visitante</dt>
        <dd>{trip.visitor}</dd>
        <dt className="text-muted">Ruta</dt>
        <dd>
          {trip.route.name} ({kindText(trip.routeKind)})
        </dd>
        <dt className="text-muted">Inicio</dt>
        <dd className="num">{formatDateTime(trip.startedAt)}</dd>
        <dt className="text-muted">Fin</dt>
        <dd className="text-faint">Se guarda al terminar</dd>
      </dl>
      {trip.previousTripDate !== null && (
        <p className="flex items-start gap-2 text-[12.5px] text-muted">
          <Icon name="route" size={15} />
          Ya recorriste esta ruta el {formatDate(trip.previousTripDate)}. Este es un registro nuevo y el anterior no cambia.
        </p>
      )}
    </aside>
  );
}

export function ActiveTripsView(props: ActiveTripsProps) {
  let keep: Record<string, string> = {};
  if (props.keep !== undefined) {
    keep = props.keep;
  }
  function renderDetour(detour: TripDetour) {
    const key = detour.incident.number + " " + detour.incident.road + " " + detour.incident.segment;
    return <DetourCard key={key} detour={detour} modeAction={props.basePath} keep={keep} />;
  }
  function renderTrip(trip: ActiveTrip) {
    return (
      <div key={trip.id} className="grid gap-4">
        {trip.detours.map(renderDetour)}
        <div className="grid items-start gap-4 lg:grid-cols-[minmax(0,1.4fr)_minmax(0,1fr)]">
          <TripProgress
            id={trip.id}
            routeName={trip.route.name}
            startedAt={trip.startedAt}
            elapsedSeconds={trip.elapsedSeconds}
            landmarks={trip.landmarks}
            passAction={props.passAction}
            finishAction={props.finishAction}
          />
          <RegistryCard trip={trip} />
        </div>
        <Link href={props.routeLink(trip.route)} className="text-[13px] font-medium text-accent-2 underline-offset-2 hover:underline">
          Ver el detalle de la ruta
        </Link>
      </div>
    );
  }

  let content = <div className="grid gap-8">{props.trips.map(renderTrip)}</div>;
  if (props.trips.length === 0) {
    content = (
      <div className="rounded-[12px] border border-line bg-surface">
        <EmptyState title="No tienes recorridos en curso">Elige una ruta y pulsa «Iniciar recorrido» en su detalle.</EmptyState>
        <div className="flex justify-center pb-10">
          <Link href={props.exploreHref} className={buttonClass("primary")}>
            Explorar rutas
          </Link>
        </div>
      </div>
    );
  }

  return (
    <>
      <MyTripsHeader basePath={props.basePath} active="curso" counts={props.counts} />
      <div className="mt-5">{content}</div>
    </>
  );
}

export interface TripHistoryRow {
  id: number;
  route: RouteKey;
  startedAt: string;
  finishedAt: string | null;
  status: "completado" | "abandonado" | null;
  passed: number;
  total: number;
}

export interface TripHistoryProps {
  basePath: string;
  historyPath: string;
  counts: { active: number; history: number };
  params: ListParams;
  rows: TripHistoryRow[];
  total: number;
  routeLink: (key: RouteKey) => string;
}

const HISTORY_COLUMNS: DataColumn[] = [
  { key: "id", label: "Recorrido", sortable: true },
  { key: "ruta", label: "Ruta", sortable: true },
  { key: "inicio", label: "Inicio", sortable: true },
  { key: "fin", label: "Fin" },
  { key: "estado", label: "Estado", sortable: true },
  { key: "hitos", label: "Hitos", align: "right" },
];

function statusBadge(status: "completado" | "abandonado" | null) {
  let tone: BadgeTone = "ok";
  let label = "En curso";
  if (status === "completado") {
    tone = "neutral";
    label = "Completado";
  }
  if (status === "abandonado") {
    tone = "warn";
    label = "Abandonado";
  }
  return (
    <Badge tone={tone} dot>
      {label}
    </Badge>
  );
}

export function TripHistoryView(props: TripHistoryProps) {
  function toRow(trip: TripHistoryRow): DataRow {
    let finished = <span className="text-faint">—</span>;
    if (trip.finishedAt !== null) {
      finished = <span className="num">{formatDateTime(trip.finishedAt)}</span>;
    }
    return {
      id: String(trip.id),
      cells: {
        id: <span className="num font-medium">n.º {trip.id}</span>,
        ruta: (
          <Link href={props.routeLink(trip.route)} className="font-medium text-ink hover:underline">
            {trip.route.name}
          </Link>
        ),
        inicio: <span className="num">{formatDateTime(trip.startedAt)}</span>,
        fin: finished,
        estado: statusBadge(trip.status),
        hitos: (
          <span className={classNames("num", trip.passed < trip.total && "text-muted")}>
            {formatNumber(trip.passed)} de {formatNumber(trip.total)}
          </span>
        ),
      },
    };
  }
  return (
    <>
      <MyTripsHeader basePath={props.basePath} active="historial" counts={props.counts} />
      <div className="mt-5 grid gap-3">
        <DataTable
          basePath={props.historyPath}
          params={props.params}
          columns={HISTORY_COLUMNS}
          rows={props.rows.map(toRow)}
          total={props.total}
          itemLabel="recorridos"
          searchPlaceholder="Buscar por ruta"
          emptyTitle="No hay recorridos con esa ruta"
          emptyText="Cuando inicies un recorrido aparecerá aquí, con su ruta, fechas y estado."
        />
        <p className="flex items-start gap-2 text-[12.5px] text-muted">
          <Icon name="info" size={15} />
          Cada vez que repites una ruta se crea un registro nuevo; los anteriores no cambian.
        </p>
      </div>
    </>
  );
}
