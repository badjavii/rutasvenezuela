import { Callout } from "@/components/ui/callout";
import { Icon } from "@/components/ui/icon";
import { TRAVEL_MODES } from "@/lib/catalog-values";
import { classNames } from "@/lib/class-names";
import { asSentence, detourVerdict } from "@/lib/detour";
import type { DetourCandidate } from "@/lib/detour";
import { ModeSelect } from "./mode-select";

// Desvío por incidencia (VA-2). Con una incidencia activa en un tramo de la ruta se
// avisa y se muestran los tramos conectados: los que sirven de desvío y los descartados
// con su motivo (criterio 2); si ninguno sirve, se dice (criterio 3). Con una
// preliminar solo hay un aviso y no se desvía (criterio 1). El modo es la preferencia
// de la ruta dinámica o el que elige el visitante en una ruta fija.

export interface DetourOption extends DetourCandidate {
  road: string;
  segment: number;
}

export interface TripIncident {
  number: number;
  severity: string;
  status: "activa" | "preliminar";
  narrative: string;
  road: string;
  segment: number;
}

export interface TripDetour {
  incident: TripIncident;
  mode: string;
  modeFromRoute: boolean;
  options: DetourOption[];
}

export function DetourCard({ detour, modeAction, keep }: { detour: TripDetour; modeAction: string; keep: Record<string, string> }) {
  const { incident } = detour;
  if (incident.status === "preliminar") {
    return (
      <Callout tone="warn" title="Aviso sin verificar.">
        Reporte preliminar n.º {incident.number} en {incident.road}, tramo {incident.segment}: {asSentence(incident.narrative)} Severidad: {incident.severity}. Un funcionario aún no lo confirma, así que la ruta no cambia y no hay desvío.
      </Callout>
    );
  }

  let usable = 0;
  function renderOption(option: DetourOption) {
    const verdict = detourVerdict(option, detour.mode);
    let tag = null;
    let icon: "check-circle" | "x" = "x";
    if (verdict.usable) {
      icon = "check-circle";
      usable++;
      tag = <span className="rounded-full bg-accent-soft px-2.5 py-0.5 text-xs font-medium text-accent-2">Desvío posible</span>;
    }
    return (
      <li key={option.road + option.segment} className={classNames("flex items-center gap-3 border-b border-line-2 px-5 py-3 last:border-b-0", !verdict.usable && "text-muted")}>
        <span className={classNames(verdict.usable && "text-accent", !verdict.usable && "text-faint")}>
          <Icon name={icon} size={16} />
        </span>
        <div className="min-w-0 flex-1">
          <p className={classNames("text-[13.5px] font-medium", verdict.usable && "text-ink")}>
            {option.road}, tramo {option.segment}
          </p>
          <p className="text-[12px]">{verdict.reason}</p>
        </div>
        {tag}
      </li>
    );
  }
  const rows = detour.options.map(renderOption);

  let title = "Incidencia activa en tu ruta.";
  let lead = "Te proponemos los tramos conectados que sirven de desvío.";
  if (usable === 0) {
    title = "Incidencia activa en tu ruta y no hay desvío.";
    lead = "Ninguno de los tramos conectados está libre de incidencias activas y permite tu modo de transporte.";
  }

  let modeControl = <span className="text-[12.5px] text-muted">Tu modo de transporte: {detour.mode}, la preferencia de la ruta.</span>;
  if (!detour.modeFromRoute) {
    modeControl = <ModeSelect action={modeAction} current={detour.mode} options={TRAVEL_MODES} label="Tu modo de transporte" keep={keep} />;
  }

  return (
    <section aria-label="Desvío" className="overflow-hidden rounded-[12px] border border-crit-line bg-surface">
      <div role="alert" className="border-b border-crit-line bg-crit-soft px-5 py-3 text-[13.5px] text-crit">
        <b className="font-semibold">{title}</b> {asSentence(incident.narrative)} En {incident.road}, tramo {incident.segment} (n.º {incident.number}, severidad: {incident.severity}). {lead}
      </div>
      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-line-2 px-5 py-3">
        <p className="text-[13px] font-medium text-ink">Tramos conectados al tramo {incident.segment}</p>
        {modeControl}
      </div>
      <ul>{rows}</ul>
    </section>
  );
}
