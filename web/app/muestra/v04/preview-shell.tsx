import Link from "next/link";
import type { ReactNode } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { RouteDetail, routeTabHref } from "@/components/views/route-detail/route-detail";
import type { RouteTabId } from "@/components/views/route-detail/route-detail";
import { classNames } from "@/lib/class-names";
import { BASE_PATH, COUNTS, OVERVIEW, STEPS } from "./sample";

// Marco de la muestra de V04: el detalle de la ruta con la pestaña activa y un
// interruptor para ver los estados vacíos (?vacio=1).

function StateSwitch({ active, empty }: { active: RouteTabId; empty: boolean }) {
  const path = routeTabHref(BASE_PATH, active);
  const link = "rounded-[7px] px-2.5 py-1 font-medium";
  return (
    <div className="mb-5 flex items-center gap-2 text-[12.5px] text-muted">
      <span>Muestra · estado</span>
      <div className="flex gap-1 rounded-[9px] bg-track p-1">
        <Link href={path} className={classNames(link, !empty && "bg-surface text-ink shadow-sm")}>
          Con datos
        </Link>
        <Link href={path + "?vacio=1"} className={classNames(link, empty && "bg-surface text-ink shadow-sm")}>
          Sin resultados
        </Link>
      </div>
    </div>
  );
}

export function RoutePreviewShell({ active, empty, children }: { active: RouteTabId; empty: boolean; children: ReactNode }) {
  return (
    <AppShell role="rol_visitante" user={{ name: "Visitante de muestra", detail: "sin sesión" }}>
      <StateSwitch active={active} empty={empty} />
      <RouteDetail
        basePath={BASE_PATH}
        exploreHref="/muestra/v02"
        overview={OVERVIEW}
        steps={STEPS}
        active={active}
        counts={COUNTS}
        startHref="/muestra/v06"
      >
        {children}
      </RouteDetail>
    </AppShell>
  );
}
