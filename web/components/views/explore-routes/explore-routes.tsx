import Link from "next/link";
import { RouteThumb } from "@/components/routes/route-thumb";
import { Badge } from "@/components/ui/badge";
import { buttonClass } from "@/components/ui/button";
import { Callout } from "@/components/ui/callout";
import { EmptyState } from "@/components/ui/empty-state";
import { Icon } from "@/components/ui/icon";
import { PageHeader } from "@/components/ui/page-header";
import { formatDuration, formatNumber, formatRating } from "@/lib/format";
import { routeHref } from "@/lib/route-links";
import type { RouteKey } from "@/lib/route-links";
import type { ExploreCatalog, ExploreFilters } from "@/server/routes/explore-filters";
import { OrderSelect } from "./order-select";
import { TerritoryPicker } from "./territory-picker";

// V02 · Explorar rutas (HU-03). Lista las rutas fijas y las dinámicas públicas que
// incluyen al menos un hito de la categoría elegida y tienen origen en el municipio o
// el estado elegido. La página lee la URL con parseExploreFilters y, si el filtro está
// completo, pide los resultados a la rutina; aquí solo se presentan.

export interface ExploreResult {
  key: RouteKey;
  kind: "fija" | "dinámica";
  origin: string;
  matchingLandmarks: number;
  totalLandmarks: number;
  durationMinutes: number | null;
  difficulty: string | null;
  rating: number | null;
  evaluations: number;
  creator: string | null;
}

export interface ExploreRoutesProps {
  basePath: string;
  catalog: ExploreCatalog;
  filters: ExploreFilters;
  results: ExploreResult[];
}

const FORM_ID = "explore-form";
const FIELD = "h-9 w-full rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px]";

function placeLabel(filters: ExploreFilters): string {
  if (filters.scope === "estado") {
    return "el estado " + filters.state;
  }
  return filters.municipality + ", " + filters.state;
}

function routesLabel(count: number): string {
  if (count === 1) {
    return "1 ruta";
  }
  return formatNumber(count) + " rutas";
}

function difficultyLabel(difficulty: string | null): string {
  if (difficulty === null) {
    return "Dificultad sin dato";
  }
  return "Dificultad " + difficulty.toLowerCase();
}

function ResultRow({ result, category, promotionsHref }: { result: ExploreResult; category: string; promotionsHref: string }) {
  let kind = <Badge tone="neutral">Ruta fija</Badge>;
  if (result.kind === "dinámica") {
    kind = <Badge tone="line">Dinámica pública</Badge>;
  }
  return (
    <div
      className="relative grid items-center gap-4 rounded-[14px] border border-line bg-surface p-3.5 hover:border-[#cfcbc2] sm:grid-cols-[132px_minmax(0,1fr)_auto] sm:gap-[22px]"
    >
      <span className="hidden sm:block">
        <RouteThumb name={result.key.name} />
      </span>
      <div className="min-w-0">
        <span className="flex flex-wrap items-center gap-x-2 text-[12.5px] text-muted">
          {kind}
          {result.creator !== null && <span>creada por {result.creator}</span>}
        </span>
        <h4 className="mt-1 text-base font-semibold tracking-tight">{result.key.name}</h4>
        <p className="mt-1.5 flex items-start gap-1.5 text-[13px] text-ink-2">
          <span className="mt-0.5 text-accent">
            <Icon name="check" size={14} />
          </span>
          {result.matchingLandmarks} de {result.totalLandmarks} hitos son de categoría {category}
        </p>
        <div className="mt-2 flex flex-wrap gap-x-[18px] gap-y-1 text-[12.5px] text-muted">
          <span className="inline-flex items-center gap-1.5">
            <Icon name="pin" size={14} />
            Origen: {result.origin} · {result.key.municipality}, {result.key.state}
          </span>
          <span className="inline-flex items-center gap-1.5">
            <Icon name="clock" size={14} />
            {formatDuration(result.durationMinutes)}
          </span>
          <span className="inline-flex items-center gap-1.5">
            <Icon name="gauge" size={14} />
            {difficultyLabel(result.difficulty)}
          </span>
        </div>
      </div>
      <div className="flex items-center justify-between gap-2.5 sm:flex-col sm:items-end">
        <span className="flex items-center gap-1.5 font-semibold">
          <Icon name="star" size={16} />
          {formatRating(result.rating)}
          {result.rating !== null && <span className="text-[12.5px] font-normal text-muted">{formatNumber(result.evaluations)} evaluaciones</span>}
        </span>
        <Link href={promotionsHref} className="relative z-10 text-sm font-medium text-accent hover:underline" aria-label={"Promociones de " + result.key.name}>Promociones</Link>
        <Link href={routeHref(result.key)} className={buttonClass("ghost") + " after:absolute after:inset-0"} aria-label={"Ver ruta " + result.key.name}>
          Ver ruta
          <Icon name="arrow-right" size={14} />
        </Link>
      </div>
    </div>
  );
}

export function ExploreRoutes({ basePath, catalog, filters, results }: ExploreRoutesProps) {
  function renderCategory(category: string) {
    return (
      <option key={category} value={category}>
        {category}
      </option>
    );
  }

  function renderResult(result: ExploreResult) {
    const path = routeHref(result.key);
    let promotionsHref = path + "/promociones";
    if (basePath === "/muestra/v02") promotionsHref = "/muestra/v04/promociones";
    return <ResultRow key={path} result={result} category={filters.category} promotionsHref={promotionsHref} />;
  }

  return (
    <>
      <PageHeader title="Explorar rutas" description="Rutas con al menos un hito de la categoría elegida y con origen en el territorio elegido." />

      <form
        id={FORM_ID}
        method="get"
        action={basePath}
        className="mt-[18px] grid items-end gap-3 rounded-[14px] border border-line bg-surface p-4 md:grid-cols-[1.1fr_auto_1fr_1fr_auto]"
      >
        <label className="grid gap-1.5 text-[13px] font-medium text-ink-2">
          Categoría de hito
          <select name="categoria" defaultValue={filters.category} required className={FIELD}>
            <option value="">Elige una categoría</option>
            {catalog.categories.map(renderCategory)}
          </select>
        </label>
        <TerritoryPicker territories={catalog.territories} scope={filters.scope} state={filters.state} municipality={filters.municipality} />
        <button type="submit" className={buttonClass("primary") + " md:col-start-5"}>
          <Icon name="search" size={16} />
          Buscar rutas
        </button>
      </form>

      {!filters.ready && (
        <div className="mt-6 rounded-[14px] border border-line bg-surface">
          <EmptyState title="Elige una categoría y un territorio">Verás las rutas fijas y las rutas dinámicas públicas que pasan por hitos de esa categoría.</EmptyState>
        </div>
      )}

      {filters.ready && results.length === 0 && (
        <div className="mt-6 rounded-[14px] border border-line bg-surface">
          <EmptyState title={"No hay rutas con hitos de categoría " + filters.category + " en " + placeLabel(filters)}>
            Ninguna ruta fija o dinámica pública con origen ahí incluye un hito de esa categoría. Prueba buscar por estado o elige otra categoría.
          </EmptyState>
        </div>
      )}

      {filters.ready && results.length > 0 && (
        <section className="mt-6">
          <div className="flex flex-wrap items-baseline justify-between gap-3">
            <h3 className="text-[15px] font-semibold">
              {routesLabel(results.length)} con hitos de categoría {filters.category} en {placeLabel(filters)}
            </h3>
            <OrderSelect form={FORM_ID} order={filters.order} />
          </div>
          <div className="mt-3.5 flex flex-col gap-2.5">{results.map(renderResult)}</div>
          <div className="mt-3">
            <Callout tone="info">Aparecen las rutas fijas y las rutas dinámicas que sus autores marcaron como públicas. Las rutas privadas de otros visitantes no aparecen.</Callout>
          </div>
        </section>
      )}
    </>
  );
}
