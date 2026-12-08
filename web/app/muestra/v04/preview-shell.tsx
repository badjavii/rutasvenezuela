import Link from "next/link";
import type { ReactNode } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { RouteDetail, routeTabHref } from "@/components/views/route-detail/route-detail";
import type { RouteTabId } from "@/components/views/route-detail/route-detail";
import { classNames } from "@/lib/class-names";
import { startSampleTrip } from "./actions";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { BASE_PATH, COUNTS, OVERVIEW, PRIVATE_OVERVIEW, PRIVATE_STEPS, STEPS } from "./sample";

// Marco de la muestra de V04: el detalle de la ruta con la pestaña activa y un
// interruptor para ver los estados vacíos (?vacio=1) o una ruta dinámica privada de
// otro visitante (?privada=1), que no se puede iniciar (HU-21, criterio 2).

export type PreviewVariant = "datos" | "vacio" | "privada";

export function previewVariant(raw: RawSearchParams): PreviewVariant {
  if (firstValue(raw.vacio) === "1") {
    return "vacio";
  }
  if (firstValue(raw.privada) === "1") {
    return "privada";
  }
  return "datos";
}

function StateSwitch({ active, variant }: { active: RouteTabId; variant: PreviewVariant }) {
  const path = routeTabHref(BASE_PATH, active);
  const link = "rounded-[7px] px-2.5 py-1 font-medium";
  const empty = variant === "vacio";
  return (
    <div className="mb-5 flex items-center gap-2 text-[12.5px] text-muted">
      <span>Muestra · estado</span>
      <div className="flex gap-1 rounded-[9px] bg-track p-1">
        <Link href={path} className={classNames(link, variant === "datos" && "bg-surface text-ink shadow-sm")}>
          Con datos
        </Link>
        <Link href={path + "?vacio=1"} className={classNames(link, empty && "bg-surface text-ink shadow-sm")}>
          Sin resultados
        </Link>
        <Link href={path + "?privada=1"} className={classNames(link, variant === "privada" && "bg-surface text-ink shadow-sm")}>
          Ruta privada ajena
        </Link>
      </div>
    </div>
  );
}

/** @brief Marco de V04; headerExtra permite mostrar el semáforo VA-4 en el encabezado. */
export function RoutePreviewShell({ active, variant, children, headerExtra }: { active: RouteTabId; variant: PreviewVariant; children: ReactNode; headerExtra?: ReactNode }) {
  let overview = OVERVIEW;
  let steps = STEPS;
  const counts = { ...COUNTS };
  if (variant !== "datos") {
    counts.promociones = 0;
    counts.valoraciones = 0;
    overview = { ...overview, rating: null, ratingCount: 0 };
  }
  if (variant === "privada") {
    overview = PRIVATE_OVERVIEW;
    steps = PRIVATE_STEPS;
  }
  return (
    <AppShell role="rol_visitante" user={{ name: "Visitante de muestra", detail: "sin sesión" }}>
      <StateSwitch active={active} variant={variant} />
      <RouteDetail
        basePath={BASE_PATH}
        exploreHref="/muestra/v02"
        overview={overview}
        steps={steps}
        active={active}
        counts={counts}
        headerExtra={headerExtra}
        startAction={startSampleTrip}
      >
        {children}
      </RouteDetail>
    </AppShell>
  );
}
