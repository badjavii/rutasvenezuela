import { EmptyState } from "@/components/ui/empty-state";
import { Icon } from "@/components/ui/icon";
import { PageHeader } from "@/components/ui/page-header";
import { formatDate, formatNumber, formatPercent, formatRating } from "@/lib/format";
import { axisTicks, completionRatio, routeFlowTotals } from "@/lib/route-flow";
import type { RouteFlowCounts } from "@/lib/route-flow";
import type { TerritoryOption } from "@/lib/territory";
import type { RouteFlowFilters } from "@/server/reports/route-flow-filters";
import { RouteFlowFiltersForm } from "./route-flow-filters";

// V21 · RP-3, afluencia y calidad percibida por ruta, para la institución y sus
// funcionarios. El gestor devuelve una fila por ruta fija o dinámica pública con origen
// en los municipios de competencia (criterios 5 y 6): recorridos iniciados en el rango,
// completados y abandonados (criterio 1), promedios de todas sus evaluaciones del rango
// (criterio 2) y el hito con más pasos registrados (criterio 4).

export interface RouteFlowRow extends RouteFlowCounts {
  id: string;
  name: string;
  kind: "fija" | "dinámica pública";
  originState: string;
  originMunicipality: string;
  topLandmark: { name: string; passes: number } | null;
}

export interface RouteFlowReportProps {
  basePath: string;
  institution: string;
  competence: TerritoryOption[];
  filters: RouteFlowFilters;
  rows: RouteFlowRow[];
}

const SERIES = [
  { key: "completed", label: "Completados", className: "bg-series-1" },
  { key: "abandoned", label: "Abandonados", className: "bg-series-2" },
  { key: "ongoing", label: "En curso", className: "bg-series-3" },
] as const;

function plural(count: number, one: string, many: string): string {
  if (count === 1) {
    return formatNumber(count) + " " + one;
  }
  return formatNumber(count) + " " + many;
}

function scopeText(institution: string, competence: TerritoryOption[]): string {
  let count = 0;
  for (const territory of competence) {
    count += territory.municipalities.length;
  }
  if (count === 1) {
    return "Rutas fijas y dinámicas públicas con origen en el municipio donde " + institution + " tiene competencia.";
  }
  return "Rutas fijas y dinámicas públicas con origen en los " + count + " municipios donde " + institution + " tiene competencia.";
}

function sortByStarted(first: RouteFlowRow, second: RouteFlowRow): number {
  return second.started - first.started;
}

function percentText(completed: number, started: number): string {
  const ratio = completionRatio(completed, started);
  if (ratio === null) {
    return "Sin recorridos";
  }
  return formatPercent(ratio);
}

function Kpi({ label, value, unit, detail }: { label: string; value: string; unit?: string; detail?: string }) {
  return (
    <div className="py-4">
      <p className="text-[12px] text-muted">{label}</p>
      <p className="num mt-1 text-[24px] font-semibold leading-tight tracking-tight text-ink">
        {value}
        {unit !== undefined && <small className="ml-1 text-[13px] font-normal tracking-normal text-muted">{unit}</small>}
      </p>
      {detail !== undefined && <p className="mt-1 text-[12px] text-muted">{detail}</p>}
    </div>
  );
}

function ratingValue(value: number | null): { value: string; unit?: string } {
  if (value === null) {
    return { value: "—", unit: "sin evaluaciones" };
  }
  return { value: formatRating(value), unit: "de 5" };
}

function FlowChart({ rows }: { rows: RouteFlowRow[] }) {
  let max = 0;
  for (const row of rows) {
    max = Math.max(max, row.started);
  }
  const ticks = axisTicks(max);
  const scale = ticks[ticks.length - 1];

  function renderLegend(series: (typeof SERIES)[number]) {
    return (
      <span key={series.key} className="flex items-center gap-1.5">
        <i aria-hidden="true" className={"h-2.5 w-2.5 rounded-[3px] " + series.className} />
        {series.label}
      </span>
    );
  }

  function renderTick(tick: number) {
    return <span key={tick}>{formatNumber(tick)}</span>;
  }

  function renderBar(row: RouteFlowRow) {
    const ongoing = row.started - row.completed - row.abandoned;
    const values = { completed: row.completed, abandoned: row.abandoned, ongoing: ongoing };

    function renderSegment(series: (typeof SERIES)[number]) {
      const value = values[series.key];
      if (value <= 0) {
        return null;
      }
      return <i key={series.key} className={"block h-full first:rounded-l-[2px] last:rounded-r-[4px] " + series.className} style={{ flexGrow: value, flexBasis: 0 }} />;
    }

    function renderDetail(series: (typeof SERIES)[number]) {
      return (
        <span key={series.key} className="flex items-center gap-2">
          <i aria-hidden="true" className={"h-2 w-2 rounded-[2px] " + series.className} />
          <span className="flex-1">{series.label}</span>
          <span className="num font-medium text-ink">{formatNumber(values[series.key])}</span>
        </span>
      );
    }

    const tooltipId = "flujo-" + row.id;
    return (
      <li key={row.id} className="grid gap-1 sm:grid-cols-[14rem_minmax(0,1fr)_4rem] sm:items-center sm:gap-4">
        <span className="truncate text-[13px] text-ink-2">{row.name}</span>
        <div tabIndex={0} aria-describedby={tooltipId} className="group relative h-6 rounded outline-none focus-visible:ring-2 focus-visible:ring-accent-line">
          <div className="flex h-full items-center">
            <div className="flex h-3.5 gap-[2px]" style={{ width: (row.started / scale) * 100 + "%" }}>
              {SERIES.map(renderSegment)}
            </div>
            <span className="num ml-2 text-[12.5px] text-ink-2 sm:hidden">{formatNumber(row.started)}</span>
          </div>
          <div
            id={tooltipId}
            role="tooltip"
            className="pointer-events-none invisible absolute left-0 top-full z-10 mt-1 grid w-56 gap-1 rounded-[10px] border border-line bg-surface p-3 text-[12px] text-muted opacity-0 shadow-lg transition-opacity group-hover:visible group-hover:opacity-100 group-focus:visible group-focus:opacity-100"
          >
            <span className="font-medium text-ink">{row.name}</span>
            {SERIES.map(renderDetail)}
            <span className="flex justify-between border-t border-line-2 pt-1">
              Iniciados <span className="num font-medium text-ink">{formatNumber(row.started)}</span>
            </span>
          </div>
        </div>
        <span className="num hidden text-right text-[12.5px] text-ink-2 sm:block">{formatNumber(row.started)}</span>
      </li>
    );
  }

  return (
    <section aria-label="Recorridos iniciados por ruta" className="rounded-[12px] border border-line bg-surface px-5 py-5">
      <div className="mb-4 flex flex-wrap items-baseline justify-between gap-3">
        <h2 className="text-[14.5px] font-semibold text-ink">Recorridos iniciados por ruta</h2>
        <div className="flex flex-wrap gap-4 text-[12px] text-muted">{SERIES.map(renderLegend)}</div>
      </div>
      <ul className="grid gap-3">{rows.map(renderBar)}</ul>
      <div aria-hidden="true" className="mt-2 hidden gap-4 font-mono text-[11px] text-faint sm:grid sm:grid-cols-[14rem_minmax(0,1fr)_4rem]">
        <span />
        <div className="flex justify-between">{ticks.map(renderTick)}</div>
        <span />
      </div>
    </section>
  );
}

// Sin evaluaciones en el rango no hay promedio: una raya, con el motivo para lectores
// de pantalla y al pasar el puntero.
function RatingCell({ value }: { value: number | null }) {
  if (value === null) {
    return (
      <span title="Sin evaluaciones" className="text-muted">
        —<span className="sr-only">Sin evaluaciones</span>
      </span>
    );
  }
  return <>{formatRating(value)}</>;
}

const TH = "px-3 py-3 text-left text-[12px] font-medium text-muted";
const TH_RIGHT = "px-3 py-3 text-right text-[12px] font-medium text-muted";
const TD = "px-3 py-3.5 align-top";
const TD_RIGHT = "num px-3 py-3.5 text-right align-top";

function FlowTable({ rows }: { rows: RouteFlowRow[] }) {
  const totals = routeFlowTotals(rows);

  function renderRow(row: RouteFlowRow) {
    let landmark = <span className="text-muted">Sin pasos registrados</span>;
    if (row.topLandmark !== null) {
      landmark = (
        <>
          {row.topLandmark.name}
          <span className="num block text-[12px] text-muted">{plural(row.topLandmark.passes, "paso", "pasos")}</span>
        </>
      );
    }
    let evaluations = "";
    if (row.evaluations > 0) {
      evaluations = plural(row.evaluations, "evaluación", "evaluaciones");
    }
    return (
      <tr key={row.id} className="border-t border-line-2">
        <td className={TD}>
          <span className="block min-w-[11rem] font-medium text-ink">{row.name}</span>
          <span className="block text-[12px] text-muted">Ruta {row.kind}</span>
        </td>
        <td className={TD + " whitespace-nowrap"}>
          {row.originMunicipality}
          <span className="block text-[12px] text-muted">{row.originState}</span>
        </td>
        <td className={TD_RIGHT}>{formatNumber(row.started)}</td>
        <td className={TD_RIGHT}>{formatNumber(row.completed)}</td>
        <td className={TD_RIGHT}>{formatNumber(row.abandoned)}</td>
        <td className={TD_RIGHT}>
<span className="whitespace-nowrap">{percentText(row.completed, row.started)}</span>
        </td>
        <td className={TD_RIGHT}>
          <RatingCell value={row.rating} />
          {evaluations !== "" && <span className="block whitespace-nowrap text-[12px] text-muted">{evaluations}</span>}
        </td>
        <td className={TD_RIGHT}>
          <RatingCell value={row.safety} />
        </td>
        <td className={TD + " min-w-[10rem]"}>{landmark}</td>
      </tr>
    );
  }

  return (
    <div className="relative overflow-x-auto rounded-[12px] border border-line bg-surface">
      <table className="w-full border-collapse text-[13.5px]">
        <caption className="sr-only">Afluencia y calidad por ruta, de más a menos recorridos iniciados</caption>
        <thead>
          <tr>
            <th scope="col" className={TH}>
              Ruta
            </th>
            <th scope="col" className={TH}>
              Origen
            </th>
            <th scope="col" className={TH_RIGHT}>
              Iniciados
            </th>
            <th scope="col" className={TH_RIGHT}>
              Completados
            </th>
            <th scope="col" className={TH_RIGHT}>
              Abandonados
            </th>
            <th scope="col" className={TH_RIGHT}>
              Finalización
            </th>
            <th scope="col" className={TH_RIGHT}>
              Calificación
            </th>
            <th scope="col" className={TH_RIGHT}>
              Seguridad
            </th>
            <th scope="col" className={TH}>
              Hito más visitado
            </th>
          </tr>
        </thead>
        <tbody>{rows.map(renderRow)}</tbody>
        <tfoot>
          <tr className="border-t border-line bg-paper font-semibold">
            <th scope="row" className={TD + " text-left"}>
              Total
            </th>
            <td className={TD + " font-normal text-muted"}>{plural(totals.routes, "ruta", "rutas")}</td>
            <td className={TD_RIGHT}>{formatNumber(totals.started)}</td>
            <td className={TD_RIGHT}>{formatNumber(totals.completed)}</td>
            <td className={TD_RIGHT}>{formatNumber(totals.abandoned)}</td>
            <td className={TD_RIGHT}>{percentText(totals.completed, totals.started)}</td>
            <td className={TD_RIGHT}>
              <RatingCell value={totals.rating} />
            </td>
            <td className={TD_RIGHT}>
              <RatingCell value={totals.safety} />
            </td>
            <td className={TD} />
          </tr>
        </tfoot>
      </table>
    </div>
  );
}

export function RouteFlowReport({ basePath, institution, competence, filters, rows }: RouteFlowReportProps) {
  const sorted = rows.slice();
  sorted.sort(sortByStarted);
  const totals = routeFlowTotals(sorted);

  let body = null;
  if (filters.error === "" && totals.started === 0) {
    let where = "Ninguna ruta de los municipios elegidos";
    if (filters.municipality !== "") {
      where = "Ninguna ruta con origen en " + filters.municipality;
    }
    body = (
      <div className="rounded-[12px] border border-line bg-surface">
        <EmptyState title="No hay recorridos en este periodo">
          {where} tuvo recorridos iniciados entre el {formatDate(filters.from)} y el {formatDate(filters.to)}. Amplía el rango de fechas o cambia el municipio.
        </EmptyState>
      </div>
    );
  } else if (filters.error === "") {
    const rating = ratingValue(totals.rating);
    const safety = ratingValue(totals.safety);
    body = (
      <>
        <div className="grid grid-cols-2 gap-x-6 border-y border-line sm:grid-cols-3 xl:grid-cols-6">
          <Kpi
            label="Recorridos iniciados"
            value={formatNumber(totals.started)}
            detail={plural(totals.routes, "ruta", "rutas") + " · " + formatNumber(totals.ongoing) + " en curso"}
          />
          <Kpi label="Completados" value={formatNumber(totals.completed)} />
          <Kpi label="Abandonados" value={formatNumber(totals.abandoned)} />
          <Kpi label="Finalización" value={percentText(totals.completed, totals.started)} />
          <Kpi label="Calificación promedio" value={rating.value} unit={rating.unit} />
          <Kpi label="Seguridad percibida" value={safety.value} unit={safety.unit} />
        </div>
        <FlowChart rows={sorted} />
        <FlowTable rows={sorted} />
        <p className="flex items-start gap-2 text-[12.5px] text-muted">
          <Icon name="info" size={15} />
          Iniciados incluye los recorridos que siguen en curso. Finalización = completados ÷ iniciados. Los promedios usan todas las evaluaciones emitidas en el rango, también las de
          un mismo visitante en viajes distintos. Las rutas dinámicas privadas de los visitantes no se listan.
        </p>
      </>
    );
  }

  return (
    <div className="grid gap-5">
      <PageHeader title="Afluencia y calidad por ruta" description={scopeText(institution, competence)} />
      <RouteFlowFiltersForm
        action={basePath}
        competence={competence}
        from={filters.from}
        to={filters.to}
        error={filters.error}
        state={filters.state}
        municipality={filters.municipality}
      />
      {body}
    </div>
  );
}
