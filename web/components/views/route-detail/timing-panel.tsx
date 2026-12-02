import { Callout } from "@/components/ui/callout";
import { EmptyState } from "@/components/ui/empty-state";
import { Icon } from "@/components/ui/icon";
import { classNames } from "@/lib/class-names";
import { formatDate, formatDuration, formatNumber, formatPercent } from "@/lib/format";
import { peakAbandonment } from "@/lib/trip-stats";
import type { DateRange } from "@/server/routes/date-range";

// Pestaña Tiempos reales de V04 (VA-1). El gestor devuelve, para los recorridos que
// empezaron en el rango (criterio 4), la secuencia de hitos con la parte de los
// recorridos que pasó por cada uno (criterio 1), cuántos abandonados tuvieron ese hito
// como último transitado (criterio 2) y el tiempo promedio hasta el hito siguiente
// (criterio 3). Las paradas no cuentan: `transita` solo guarda hitos.

export interface TimingLandmark {
  order: number;
  name: string;
  passedRatio: number;
  abandonedAfter: number;
  minutesToNext: number | null;
}

export interface TimingSummary {
  started: number;
  completed: number;
  abandoned: number;
}

export interface TimingPanelProps {
  basePath: string;
  routeName: string;
  range: DateRange;
  summary: TimingSummary;
  landmarks: TimingLandmark[];
}

function landmarkRole(index: number, total: number, order: number): string {
  if (index === 0) {
    return "Origen";
  }
  if (index === total - 1) {
    return "Destino";
  }
  return "Paso " + order;
}

function RangeForm({ basePath, range }: { basePath: string; range: DateRange }) {
  const input = "num h-9 rounded-[9px] border bg-surface px-2.5 text-[13.5px] text-ink outline-none focus:border-accent";
  let border = "border-line";
  if (range.error !== "") {
    border = "border-crit";
  }
  return (
    <form action={basePath} className="flex flex-wrap items-end gap-3">
      <label className="grid gap-1.5 text-[12px] font-medium text-muted">
        Recorridos iniciados desde
        <input type="date" name="desde" defaultValue={range.from} className={input + " " + border} />
      </label>
      <label className="grid gap-1.5 text-[12px] font-medium text-muted">
        hasta
        <input type="date" name="hasta" defaultValue={range.to} className={input + " " + border} />
      </label>
      <button type="submit" className="h-9 rounded-[9px] border border-line bg-surface px-3 text-[13px] font-medium hover:bg-side">
        Aplicar
      </button>
      {range.error !== "" && (
        <p role="alert" className="basis-full text-[13px] text-crit">
          {range.error}
        </p>
      )}
    </form>
  );
}

function periodText(range: DateRange): string {
  if (range.from !== "" && range.to !== "") {
    return "entre el " + formatDate(range.from) + " y el " + formatDate(range.to);
  }
  if (range.from !== "") {
    return "desde el " + formatDate(range.from);
  }
  if (range.to !== "") {
    return "hasta el " + formatDate(range.to);
  }
  return "";
}

export function TimingPanel({ basePath, routeName, range, summary, landmarks }: TimingPanelProps) {
  const counts: number[] = [];
  for (const landmark of landmarks) {
    counts.push(landmark.abandonedAfter);
  }
  const peak = peakAbandonment(counts);

  function renderLandmark(landmark: TimingLandmark, index: number) {
    const isPeak = index === peak;
    const last = index === landmarks.length - 1;
    let gap = null;
    if (!last || landmark.abandonedAfter > 0) {
      let minutes = "";
      if (landmark.minutesToNext !== null) {
        minutes = formatDuration(Math.round(landmark.minutesToNext)) + " promedio";
      }
      gap = (
        <div className="grid grid-cols-[1.5rem_minmax(0,1fr)] gap-3">
          <span aria-hidden="true" className="mx-auto h-full min-h-7 w-0.5 bg-line" />
          <p className="flex flex-wrap items-center gap-x-3 gap-y-1 py-1.5 text-[12.5px] text-muted">
            {minutes !== "" && <span>{minutes}</span>}
            {landmark.abandonedAfter > 0 && (
              <span className={classNames(isPeak && "font-semibold text-crit")}>
                {formatNumber(landmark.abandonedAfter)} abandonan aquí
                {isPeak && " · el punto de mayor abandono"}
              </span>
            )}
          </p>
        </div>
      );
    }
    return (
      <li key={landmark.order}>
        <div className="grid grid-cols-[1.5rem_minmax(0,1fr)_minmax(5rem,12rem)_4.5rem] items-center gap-3">
          <span className="num grid h-6 w-6 place-items-center rounded-full bg-ink text-[11px] font-semibold text-white">{landmark.order}</span>
          <div className="min-w-0">
            <p className="truncate text-[13.5px] font-medium text-ink">{landmark.name}</p>
            <p className="text-[12px] text-muted">{landmarkRole(index, landmarks.length, landmark.order)}</p>
          </div>
          <div aria-hidden="true" className="h-2 overflow-hidden rounded-full bg-track">
            <div className="h-full rounded-full bg-accent" style={{ width: Math.min(100, landmark.passedRatio * 100) + "%" }} />
          </div>
          <span className="num text-right text-[13px] font-medium">{formatPercent(landmark.passedRatio)}</span>
        </div>
        {gap}
      </li>
    );
  }

  const period = periodText(range);
  let body = null;
  if (range.error === "" && summary.started === 0) {
    let text = "Ningún visitante ha iniciado " + routeName + ".";
    if (period !== "") {
      text = "Ningún visitante inició " + routeName + " " + period + ". Amplía el rango de fechas.";
    }
    body = (
      <div className="rounded-[12px] border border-line bg-surface">
        <EmptyState title="Esta ruta no tiene recorridos registrados">{text}</EmptyState>
      </div>
    );
  } else if (range.error === "") {
    let peakCallout = null;
    if (peak !== null && summary.abandoned > 0) {
      const landmark = landmarks[peak];
      peakCallout = (
        <Callout tone="crit" title={"Después de " + landmark.name + "."}>
          Ahí terminan {formatNumber(landmark.abandonedAfter)} de los {formatNumber(summary.abandoned)} recorridos abandonados (
          {formatPercent(landmark.abandonedAfter / summary.abandoned)}).
        </Callout>
      );
    }
    body = (
      <>
        <ol className="rounded-[12px] border border-line bg-surface px-5 py-4">{landmarks.map(renderLandmark)}</ol>
        {peakCallout}
        <p className="flex items-start gap-2 text-[12.5px] text-muted">
          <Icon name="info" size={15} />
          El porcentaje es la parte de los recorridos del periodo que pasó por cada hito. El tiempo entre hitos sale de la fecha y hora en que cada recorrido pasó por uno y por el siguiente.
        </p>
      </>
    );
  }

  return (
    <section aria-label="Tiempos reales" className="grid gap-4">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <RangeForm basePath={basePath} range={range} />
        {range.error === "" && summary.started > 0 && (
          <p className="flex flex-wrap gap-x-4 gap-y-1 text-[13px] text-muted">
            <span>
              <b className="num font-semibold text-ink">{formatNumber(summary.started)}</b> recorridos
            </span>
            <span>
              <b className="num font-semibold text-ink">{formatNumber(summary.completed)}</b> completados
            </span>
            <span>
              <b className="num font-semibold text-ink">{formatNumber(summary.abandoned)}</b> abandonados
            </span>
          </p>
        )}
      </div>
      {body}
    </section>
  );
}
