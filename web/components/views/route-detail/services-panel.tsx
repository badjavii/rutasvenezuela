import { Callout } from "@/components/ui/callout";
import { EmptyState } from "@/components/ui/empty-state";
import { Icon } from "@/components/ui/icon";
import { MODE_SPEEDS } from "@/lib/catalog-values";
import { formatDistance, formatDuration, formatTime } from "@/lib/format";
import { summarizeDays } from "@/lib/schedule";
import type { ScheduleRow } from "@/lib/schedule";
import type { ServiceFilters } from "@/server/routes/service-filters";
import { ServiceFilterForm } from "./service-filter-form";
import type { StepKind } from "./step-node";

// Pestaña Servicios de V04 (HU-04). El gestor devuelve los comercios de la tipología a
// 500 m o menos de algún hito o parada (criterio 2), con su distancia y su tiempo ya
// calculados (criterios 3 a 6); la vista solo los muestra.

export interface ServiceResult {
  rif: string;
  name: string;
  near: string;
  nearKind: StepKind;
  schedule: ScheduleRow[];
  distance: number;
  minutes: number;
}

export interface ServicesPanelProps {
  basePath: string;
  routeName: string;
  filters: ServiceFilters;
  results: ServiceResult[];
}

function travelTime(minutes: number): string {
  const rounded = Math.round(minutes);
  if (rounded < 1) {
    return "Menos de 1 min";
  }
  return formatDuration(rounded);
}

function ScheduleCell({ rows }: { rows: ScheduleRow[] }) {
  if (rows.length === 0) {
    return <span className="text-muted">Sin horario</span>;
  }
  function renderRow(row: ScheduleRow) {
    const key = row.days.join("-") + row.opens;
    return (
      <span key={key} className="block whitespace-nowrap">
        {summarizeDays(row.days)} · {formatTime(row.opens)} a {formatTime(row.closes)}
      </span>
    );
  }
  return <>{rows.map(renderRow)}</>;
}

function calculationNote(filters: ServiceFilters): string {
  const speed = MODE_SPEEDS[filters.mode];
  const time = "El tiempo es la distancia a " + speed + " km/h (" + filters.mode + ").";
  if (filters.origin === "posicion") {
    return "Distancia en línea recta desde tu posición actual. " + time;
  }
  return (
    "Desde el inicio, la distancia suma los tramos entre hitos y paradas consecutivos hasta el punto de la ruta más cercano al comercio, más la distancia de ese punto al comercio. " +
    time
  );
}

export function ServicesPanel({ basePath, routeName, filters, results }: ServicesPanelProps) {
  function renderResult(result: ServiceResult) {
    let kind = "Hito";
    if (result.nearKind === "parada") {
      kind = "Parada";
    }
    return (
      <tr key={result.rif} className="border-t border-line-2">
        <td className="px-3.5 py-3 align-top">
          <p className="font-medium text-ink">{result.name}</p>
          <p className="num text-[12px] text-muted">{result.rif}</p>
        </td>
        <td className="px-3.5 py-3 align-top">
          <p>{result.near}</p>
          <p className="text-[12px] text-muted">{kind}</p>
        </td>
        <td className="px-3.5 py-3 align-top text-[12.5px] text-ink-2">
          <ScheduleCell rows={result.schedule} />
        </td>
        <td className="num px-3.5 py-3 text-right align-top">{formatDistance(result.distance)}</td>
        <td className="num px-3.5 py-3 text-right align-top font-medium">{travelTime(result.minutes)}</td>
      </tr>
    );
  }

  let content = (
    <div className="overflow-hidden rounded-[12px] border border-line bg-surface">
      <div className="relative overflow-x-auto">
        <table className="w-full border-collapse text-[13.5px]">
          <thead className="bg-paper text-left text-[12.5px] text-muted">
            <tr>
              <th className="px-3.5 py-3 font-medium">Comercio</th>
              <th className="px-3.5 py-3 font-medium">Cerca de</th>
              <th className="px-3.5 py-3 font-medium">Horario</th>
              <th className="px-3.5 py-3 text-right font-medium">Distancia</th>
              <th className="px-3.5 py-3 text-right font-medium">Tiempo estimado</th>
            </tr>
          </thead>
          <tbody>{results.map(renderResult)}</tbody>
        </table>
      </div>
    </div>
  );
  if (filters.needsPosition) {
    content = (
      <Callout tone="info" title="Falta tu posición.">
        Para calcular desde tu posición actual, el navegador tiene que compartir tu ubicación. Elige «Mi posición actual» y acepta el permiso, o calcula desde el inicio de la ruta.
      </Callout>
    );
  } else if (results.length === 0) {
    content = (
      <div className="rounded-[12px] border border-line bg-surface">
        <EmptyState title={"No hay comercios de tipo «" + filters.typology + "» en esta ruta"}>
          Ninguno está a 500 m o menos de un hito o una parada de {routeName}. Prueba otra tipología.
        </EmptyState>
      </div>
    );
  }

  return (
    <section aria-label="Servicios" className="grid gap-4">
      <ServiceFilterForm action={basePath} filters={filters} />
      {content}
      {!filters.needsPosition && results.length > 0 && (
        <p className="flex items-start gap-2 text-[12.5px] text-muted">
          <Icon name="info" size={15} />
          {calculationNote(filters)}
        </p>
      )}
    </section>
  );
}
