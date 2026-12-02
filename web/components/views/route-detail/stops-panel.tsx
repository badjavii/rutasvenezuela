import { Badge } from "@/components/ui/badge";
import type { BadgeTone } from "@/components/ui/badge";
import { Callout } from "@/components/ui/callout";
import { EmptyState } from "@/components/ui/empty-state";
import { Icon } from "@/components/ui/icon";
import { sentenceCase } from "@/lib/catalog-values";
import { classNames } from "@/lib/class-names";
import { formatDate } from "@/lib/format";
import { transferStatus } from "@/lib/transfer-status";
import { StepNode } from "./step-node";

// Pestaña Paradas de V04 (HU-05). Las paradas de la secuencia, en orden (criterio 1),
// con su estado y las incidencias activas o preliminares de su tramo y de los tramos
// conectados (criterio 2). Una parada en una vía con cierre total no se ofrece para
// transbordo (criterio 3) y una incidencia de un tramo no marca la vía entera
// (criterio 4): por eso cada incidencia dice su vía y su tramo.

export interface StopIncident {
  number: number;
  severity: string;
  status: "activa" | "preliminar";
  narrative: string;
  estimatedResolution: string;
  road: string;
  segment: number;
  connected: boolean;
}

export interface RouteStop {
  order: number;
  code: string;
  name: string;
  modality: string;
  road: string;
  segment: number;
  status: string;
  roadClosed: boolean;
  connectedSegments: number;
  incidents: StopIncident[];
}

function statusTone(status: string): BadgeTone {
  if (status === "activa") {
    return "ok";
  }
  if (status === "en mantenimiento") {
    return "warn";
  }
  return "neutral";
}

function where(incident: StopIncident): string {
  let place = incident.road + ", tramo " + incident.segment;
  if (incident.connected) {
    place = "un tramo conectado (" + place + ")";
  } else {
    place = "su tramo (" + place + ")";
  }
  return place;
}

function IncidentNotice({ incident }: { incident: StopIncident }) {
  if (incident.status === "preliminar") {
    return (
      <Callout tone="warn" title="Aviso sin verificar.">
        Reporte n.º {incident.number} en {where(incident)}: {incident.narrative} Severidad: {incident.severity}. Un funcionario aún no lo confirma.
      </Callout>
    );
  }
  return (
    <Callout tone="crit" title={"Incidencia activa n.º " + incident.number + " (severidad: " + incident.severity + ")."}>
      En {where(incident)}: {incident.narrative} Resolución estimada: {formatDate(incident.estimatedResolution)}.
    </Callout>
  );
}

function StopRow({ stop }: { stop: RouteStop }) {
  const statuses: string[] = [];
  let ownActive = false;
  for (const incident of stop.incidents) {
    statuses.push(incident.status);
    if (incident.status === "activa" && !incident.connected) {
      ownActive = true;
    }
  }
  const transfer = transferStatus({ stopStatus: stop.status, roadClosed: stop.roadClosed, incidentStatuses: statuses });

  let nodeTone: "normal" | "off" | "crit" = "normal";
  if (transfer.dimmed) {
    nodeTone = "off";
  } else if (statuses.includes("activa")) {
    nodeTone = "crit";
  }

  function renderIncident(incident: StopIncident) {
    return <IncidentNotice key={incident.number} incident={incident} />;
  }

  let connectedText = "ni en sus tramos conectados";
  if (stop.connectedSegments === 1) {
    connectedText = "ni en su tramo conectado";
  } else if (stop.connectedSegments > 1) {
    connectedText = "ni en sus " + stop.connectedSegments + " tramos conectados";
  }

  return (
    <li className={classNames("grid grid-cols-[auto_minmax(0,1fr)] items-start gap-3 border-b border-line-2 px-5 py-4 last:border-b-0 md:grid-cols-[auto_minmax(0,14rem)_minmax(0,1fr)_auto]", transfer.dimmed && "bg-paper")}>
      <StepNode kind="parada" order={stop.order} tone={nodeTone} />
      <div className={classNames(transfer.dimmed && "opacity-70")}>
        <p className="font-medium text-ink">{stop.name}</p>
        <p className="text-[12.5px] text-muted">
          {sentenceCase(stop.modality)} · {stop.road}, tramo {stop.segment}
        </p>
      </div>
      <div className="col-span-2 grid gap-2 text-[13px] md:col-span-1">
        {stop.roadClosed && (
          <p className="flex items-center gap-2 text-ink-2">
            <Icon name="lock" size={15} />
            {stop.road} tiene cierre total por mantenimiento.
          </p>
        )}
        {!stop.roadClosed && stop.incidents.length === 0 && (
          <p className="flex items-center gap-2 text-ink-2">
            <span className="text-accent">
              <Icon name="check-circle" size={15} />
            </span>
            Sin incidencias en el tramo {stop.segment} {connectedText}.
          </p>
        )}
        {!stop.roadClosed && stop.incidents.map(renderIncident)}
        {!stop.roadClosed && ownActive && (
          <p className="flex items-center gap-2 text-[12.5px] text-muted">
            <Icon name="info" size={14} />
            Solo afecta el tramo {stop.segment}: el resto de {stop.road} no se marca como afectado.
          </p>
        )}
      </div>
      <div className="col-span-2 grid justify-items-start gap-1 md:col-span-1 md:justify-items-end md:text-right">
        <Badge tone={statusTone(stop.status)} dot>
          {sentenceCase(stop.status)}
        </Badge>
        <small className="text-[12px] text-muted">{transfer.label}</small>
      </div>
    </li>
  );
}

export function StopsPanel({ stops }: { stops: RouteStop[] }) {
  function renderStop(stop: RouteStop) {
    return <StopRow key={stop.code} stop={stop} />;
  }
  if (stops.length === 0) {
    return (
      <div className="rounded-[12px] border border-line bg-surface">
        <EmptyState title="Esta ruta no tiene paradas en su secuencia">Sus pasos son solo hitos, así que no hay transbordos que revisar.</EmptyState>
      </div>
    );
  }
  return (
    <section aria-label="Paradas" className="grid gap-3">
      <p className="flex items-start gap-2 text-[12.5px] text-muted">
        <Icon name="info" size={15} />
        Paradas de la secuencia, en orden. Se revisa el tramo de vía de cada parada y los tramos conectados a él; un reporte sin verificar aparece como aviso.
      </p>
      <ol className="overflow-hidden rounded-[12px] border border-line bg-surface">{stops.map(renderStop)}</ol>
    </section>
  );
}
