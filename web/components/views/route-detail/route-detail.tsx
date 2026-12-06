/**
 * @file route-detail.tsx
 * @brief Encabezado, secuencia y pestañas del detalle de ruta V04.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */
import Link from "next/link";
import type { ReactNode } from "react";
import { Badge } from "@/components/ui/badge";
import { Icon } from "@/components/ui/icon";
import type { IconName } from "@/components/ui/icon";
import { TabLinks } from "@/components/ui/tab-links";
import type { TabLink } from "@/components/ui/tab-links";
import { sentenceCase } from "@/lib/catalog-values";
import { formatDistance, formatDuration, formatNumber, formatRating, formatTime } from "@/lib/format";
import type { FormAction } from "@/lib/form-state";
import { landmarkHref } from "@/lib/landmark-key";
import type { LandmarkKey } from "@/lib/landmark-key";
import type { RouteKey } from "@/lib/route-links";
import type { GeoPoint } from "@/lib/route-sketch";
import { RouteSketch } from "./route-sketch";
import type { SketchStep } from "./route-sketch";
import { StartTripButton } from "./start-trip-button";
import { StepNode } from "./step-node";
import type { StepKind } from "./step-node";

// V04 · Detalle de ruta. Encabezado, datos de la ruta, secuencia de hitos y paradas y
// pestañas. Cada pestaña es una ruta propia (/rutas/estado/municipio/nombre/paradas…)
// y la implementa el dueño de su historia: Servicios (HU-04), Paradas (HU-05), Tiempos
// reales (VA-1) y Guías (VA-3) son de Sebastián; Valoraciones (HU-06) y Promociones
// (HU-32), de Valeria; Seguridad (VA-4), de Javier. `headerExtra` deja sitio para el
// semáforo de seguridad junto a las categorías.

export type RouteTabId = "servicios" | "paradas" | "valoraciones" | "promociones" | "tiempos" | "seguridad" | "guias";

const ROUTE_TABS: { id: RouteTabId; label: string; path: string; icon: IconName }[] = [
  { id: "servicios", label: "Servicios", path: "", icon: "store" },
  { id: "paradas", label: "Paradas", path: "/paradas", icon: "bus" },
  { id: "valoraciones", label: "Valoraciones", path: "/valoraciones", icon: "star" },
  { id: "promociones", label: "Promociones", path: "/promociones", icon: "tag" },
  { id: "tiempos", label: "Tiempos reales", path: "/tiempos", icon: "clock" },
  { id: "seguridad", label: "Seguridad", path: "/seguridad", icon: "shield" },
  { id: "guias", label: "Guías", path: "/guias", icon: "users" },
];

/**
 * Resuelve la URL de una pestaña de detalle de ruta.
 */
export function routeTabHref(basePath: string, tab: RouteTabId): string {
  for (const item of ROUTE_TABS) {
    if (item.id === tab) {
      return basePath + item.path;
    }
  }
  return basePath;
}

export interface RouteOverview {
  key: RouteKey;
  kind: "fija" | "dinámica";
  categories: string[];
  durationMinutes: number | null;
  bestStart: string | null;
  difficulty: string | null;
  rating: number | null;
  ratingCount: number;
  guides: string[];
}

export interface RouteStep {
  order: number;
  kind: StepKind;
  name: string;
  detail: string;
  distanceFromPrevious: number | null;
  position: GeoPoint | null;
  unavailable: boolean;
  /** Clave del hito para abrir su ficha (V03); null en una parada. */
  landmark: LandmarkKey | null;
}

export interface RouteDetailProps {
  basePath: string;
  exploreHref: string;
  overview: RouteOverview;
  steps: RouteStep[];
  active: RouteTabId;
  counts: Partial<Record<RouteTabId, number>>;
  headerExtra?: ReactNode;
  startAction: FormAction | null;
  children: ReactNode;
}

function Fact({ icon, label, children }: { icon: IconName; label: string; children: ReactNode }) {
  return (
    <div className="grid content-start gap-1 rounded-[10px] border border-line bg-surface px-4 py-3">
      <dt className="flex items-center gap-1.5 text-[12px] text-muted">
        <Icon name={icon} size={14} />
        {label}
      </dt>
      <dd className="text-[15px] font-semibold text-ink">{children}</dd>
    </div>
  );
}

function stepRole(index: number, total: number): string {
  if (index === 0) {
    return " · origen";
  }
  if (index === total - 1) {
    return " · destino";
  }
  return "";
}

// Un hito enlaza a su ficha (V03); una parada solo muestra su nombre.
function stepName(step: RouteStep): ReactNode {
  if (step.landmark === null) {
    return step.name;
  }
  return (
    <Link href={landmarkHref(step.landmark)} className="text-accent hover:underline">
      {step.name}
    </Link>
  );
}

function Sequence({ steps }: { steps: RouteStep[] }) {
  let landmarks = 0;
  for (const step of steps) {
    if (step.kind === "hito") {
      landmarks++;
    }
  }
  function renderStep(step: RouteStep, index: number) {
    let tone: "normal" | "off" = "normal";
    if (step.unavailable) {
      tone = "off";
    }
    let distance = "";
    if (step.distanceFromPrevious !== null) {
      distance = formatDistance(step.distanceFromPrevious);
    }
    return (
      <li key={step.order} className="flex items-center gap-3 py-2">
        <StepNode kind={step.kind} order={step.order} tone={tone} />
        <div className="min-w-0 flex-1">
          <p className="truncate text-[13.5px] font-medium text-ink">{stepName(step)}</p>
          <p className="truncate text-[12px] text-muted">
            {step.detail}
            {stepRole(index, steps.length)}
          </p>
        </div>
        <span className="num text-[12px] text-muted">{distance}</span>
      </li>
    );
  }
  return (
    <section aria-labelledby="secuencia" className="rounded-[12px] border border-line bg-surface px-5 py-4">
      <h3 id="secuencia" className="text-[14.5px] font-semibold">
        Secuencia del recorrido
      </h3>
      <p className="text-[12.5px] text-muted">
        {steps.length} pasos en orden · {landmarks} hitos y {steps.length - landmarks} paradas. A la derecha, la distancia desde el paso anterior.
      </p>
      <ol className="mt-2 divide-y divide-line-2">{steps.map(renderStep)}</ol>
    </section>
  );
}

function sketchSteps(steps: RouteStep[]): SketchStep[] {
  const positioned: SketchStep[] = [];
  for (const step of steps) {
    if (step.position !== null) {
      positioned.push({ order: step.order, kind: step.kind, name: step.name, position: step.position, unavailable: step.unavailable });
    }
  }
  return positioned;
}

/**
 * Presenta la ficha de ruta y su secuencia, delegando el contenido de cada pestaña.
 * @param props - Datos y acciones proporcionados por el componente contenedor.
 */
export function RouteDetail(props: RouteDetailProps) {
  const { overview, steps } = props;
  const sketch = sketchSteps(steps);

  const tabs: TabLink[] = [];
  for (const tab of ROUTE_TABS) {
    if (tab.id === "guias" && overview.kind !== "fija") {
      continue;
    }
    let count: number | null = null;
    const known = props.counts[tab.id];
    if (known !== undefined) {
      count = known;
    }
    tabs.push({ id: tab.id, label: tab.label, href: props.basePath + tab.path, count: count, icon: tab.icon });
  }

  function renderCategory(category: string) {
    return (
      <Badge key={category} tone="line">
        {category}
      </Badge>
    );
  }

  let kindLabel = "Ruta fija";
  if (overview.kind === "dinámica") {
    kindLabel = "Ruta dinámica";
  }
  let bestStart = "Sin dato";
  if (overview.bestStart !== null) {
    bestStart = formatTime(overview.bestStart);
  }
  let difficulty = "Sin dato";
  if (overview.difficulty !== null) {
    difficulty = sentenceCase(overview.difficulty);
  }
  let origin = "";
  if (steps.length > 0) {
    origin = steps[0].name;
  }

  return (
    <div className="grid gap-6">
      <nav aria-label="Ruta de navegación" className="flex flex-wrap items-center gap-1.5 text-[12.5px] text-muted">
        <Link href={props.exploreHref} className="hover:text-ink">
          Explorar
        </Link>
        <Icon name="chevron-right" size={12} />
        <span>{overview.key.state}</span>
        <Icon name="chevron-right" size={12} />
        <span>{overview.key.municipality}</span>
        <Icon name="chevron-right" size={12} />
        <span className="text-ink">{overview.key.name}</span>
      </nav>

      <header className="flex flex-wrap items-start justify-between gap-4">
        <div className="grid gap-2">
          <div className="flex flex-wrap items-center gap-1.5">
            <Badge tone="neutral">{kindLabel}</Badge>
            {overview.categories.map(renderCategory)}
            {props.headerExtra}
          </div>
          <h1 className="text-[26px] font-semibold tracking-tight text-ink">{overview.key.name}</h1>
          <p className="flex items-center gap-1.5 text-[13.5px] text-muted">
            <Icon name="pin" size={15} />
            Origen en {origin} · municipio {overview.key.municipality}, {overview.key.state}
          </p>
        </div>
        {props.startAction !== null && <StartTripButton action={props.startAction} route={overview.key} />}
      </header>

      <dl className="grid grid-cols-2 gap-3 md:grid-cols-3 xl:grid-cols-5">
        <Fact icon="clock" label="Duración estimada">
          {formatDuration(overview.durationMinutes)}
        </Fact>
        <Fact icon="sun" label="Mejor horario de inicio">
          {bestStart}
        </Fact>
        <Fact icon="gauge" label="Dificultad">
          {difficulty}
        </Fact>
        <Fact icon="star" label="Calificación">
          {formatRating(overview.rating)}
          {overview.rating !== null && (
            <span className="ml-1.5 text-[12.5px] font-normal text-muted">{formatNumber(overview.ratingCount)} evaluaciones</span>
          )}
        </Fact>
        {overview.kind === "fija" && (
          <Fact icon="users" label="Guías adscritos">
            {overview.guides.length === 0 && <span className="text-[13px] font-normal text-muted">Sin guías adscritos</span>}
            {overview.guides.length > 0 && (
              <Link href={routeTabHref(props.basePath, "guias")} className="text-[13px] font-medium underline-offset-2 hover:underline">
                {overview.guides.join(", ")}
              </Link>
            )}
          </Fact>
        )}
      </dl>

      <div className="grid items-start gap-4 lg:grid-cols-[minmax(0,1.45fr)_minmax(0,1fr)]">
        {sketch.length >= 2 && <RouteSketch steps={sketch} />}
        <Sequence steps={steps} />
      </div>

      <div className="grid gap-5">
        <TabLinks tabs={tabs} active={props.active} label="Secciones de la ruta" />
        {props.children}
      </div>
    </div>
  );
}
