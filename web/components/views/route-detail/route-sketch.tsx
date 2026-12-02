import { projectPoints } from "@/lib/route-sketch";
import type { GeoPoint } from "@/lib/route-sketch";
import type { StepKind } from "./step-node";

// Croquis de la secuencia con la latitud y la longitud de cada hito y parada. No es un
// mapa: no hay calles de fondo, solo el orden y la forma del recorrido.

export interface SketchStep {
  order: number;
  kind: StepKind;
  name: string;
  position: GeoPoint;
  unavailable: boolean;
}

const BOX = { width: 640, height: 360, padding: 48 };

function positionOf(step: SketchStep): GeoPoint {
  return step.position;
}

function Node({ step, x, y }: { step: SketchStep; x: number; y: number }) {
  if (step.kind === "hito") {
    return (
      <g>
        <circle cx={x} cy={y} r={12} className="fill-ink" />
        <text x={x} y={y + 4} textAnchor="middle" className="fill-white font-mono text-[11px] font-semibold">
          {step.order}
        </text>
      </g>
    );
  }
  let frame = "fill-surface stroke-ink";
  let label = "fill-ink";
  let dash: string | undefined = undefined;
  if (step.unavailable) {
    frame = "fill-paper stroke-faint";
    label = "fill-faint";
    dash = "3 3";
  }
  return (
    <g>
      <rect x={x - 12} y={y - 12} width={24} height={24} rx={6} strokeWidth={1.8} strokeDasharray={dash} className={frame} />
      <text x={x} y={y + 4} textAnchor="middle" className={"font-mono text-[11px] font-semibold " + label}>
        {step.order}
      </text>
    </g>
  );
}

export function RouteSketch({ steps }: { steps: SketchStep[] }) {
  const points = projectPoints(steps.map(positionOf), BOX);
  const path: string[] = [];
  for (let index = 0; index < points.length; index++) {
    let command = "L";
    if (index === 0) {
      command = "M";
    }
    path.push(command + points[index].x.toFixed(1) + " " + points[index].y.toFixed(1));
  }
  const first = points[0];
  const last = points[points.length - 1];

  function renderNode(step: SketchStep, index: number) {
    return <Node key={step.order} step={step} x={points[index].x} y={points[index].y} />;
  }

  return (
    <figure className="hidden overflow-hidden rounded-[12px] border border-line bg-paper sm:block">
      <svg viewBox={"0 0 " + BOX.width + " " + BOX.height} role="img" aria-label="Croquis de la secuencia de la ruta" className="block h-auto w-full">
        <path d={path.join(" ")} fill="none" strokeWidth={4} strokeLinecap="round" strokeLinejoin="round" className="stroke-accent" />
        {steps.map(renderNode)}
        <g className="fill-ink text-[12px] font-medium" stroke="var(--color-paper)" strokeWidth={4} paintOrder="stroke">
          <text x={first.x} y={first.y + 30} textAnchor="middle">
            {steps[0].name}
          </text>
          <text x={last.x} y={last.y - 20} textAnchor="middle">
            {steps[steps.length - 1].name}
          </text>
        </g>
      </svg>
      <figcaption className="flex flex-wrap gap-x-4 gap-y-1 border-t border-line bg-surface px-4 py-2.5 text-[12px] text-muted">
        <span className="inline-flex items-center gap-1.5">
          <span aria-hidden="true" className="h-2.5 w-2.5 rounded-full bg-ink" />
          Hito
        </span>
        <span className="inline-flex items-center gap-1.5">
          <span aria-hidden="true" className="h-2.5 w-2.5 rounded-[3px] border-[1.5px] border-ink" />
          Parada
        </span>
        <span className="inline-flex items-center gap-1.5">
          <span aria-hidden="true" className="h-2.5 w-2.5 rounded-[3px] border-[1.5px] border-dashed border-faint" />
          Parada sin transbordo
        </span>
        <span className="ml-auto">Croquis según las coordenadas; no muestra las calles.</span>
      </figcaption>
    </figure>
  );
}
