import Link from "next/link";
import { notFound } from "next/navigation";
import type { ReactNode } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { TabLinks } from "@/components/ui/tab-links";
import { routeHref, type RouteKey } from "@/lib/route-links";

export function publishedRouteKey(params: { estado: string; municipio: string; nombre: string }): RouteKey {
  try {
    return {
      state: decodeURIComponent(params.estado),
      municipality: decodeURIComponent(params.municipio),
      name: decodeURIComponent(params.nombre),
    };
  } catch {
    notFound();
  }
}

export function PublishedRoute({ route, active, children }: {
  route: RouteKey; active: "valoraciones" | "promociones" | "seguridad"; children: ReactNode;
}) {
  const base = routeHref(route);
  const tabs = [
    { id: "valoraciones", label: "Valoraciones", href: base + "/valoraciones" },
    { id: "promociones", label: "Promociones", href: base + "/promociones" },
    { id: "seguridad", label: "Seguridad", href: base + "/seguridad" },
  ];
  return <AppShell role="rol_visitante" user={{ name: "Mi cuenta" }}>
    <div className="grid gap-6">
      <Link href="/explorar" className="w-fit text-sm font-medium text-accent hover:underline">Volver a elegir ruta</Link>
      <PageHeader title={route.name} description={route.municipality + " · " + route.state} />
      <TabLinks tabs={tabs} active={active} label="Detalle de la ruta" />
      {children}
    </div>
  </AppShell>;
}
