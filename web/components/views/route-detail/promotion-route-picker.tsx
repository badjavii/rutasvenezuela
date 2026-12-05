import Link from "next/link";
import { EmptyState } from "@/components/ui/empty-state";
import { routeHref, type RouteKey } from "@/lib/route-links";

function routeLink(route: RouteKey) {
  const href = routeHref(route) + "/promociones";
  return <li key={href}>
    <Link className="block rounded-lg border border-line bg-surface px-4 py-3 hover:border-accent" href={href}>
      <span className="block font-medium text-accent">{route.name}</span>
      <span className="text-sm text-muted">{route.municipality} · {route.state}</span>
    </Link>
  </li>;
}

export function PromotionRoutePicker({ routes }: { routes: RouteKey[] }) {
  return <section className="w-full max-w-2xl" aria-labelledby="elegir-ruta">
    <h2 id="elegir-ruta" className="mb-3 text-lg font-semibold">Promociones y valoraciones por ruta</h2>
    {routes.length > 0 && <ul className="grid gap-2 sm:grid-cols-2">{routes.map(routeLink)}</ul>}
    {routes.length === 0 && <EmptyState title="Todavía no hay rutas disponibles." />}
  </section>;
}
