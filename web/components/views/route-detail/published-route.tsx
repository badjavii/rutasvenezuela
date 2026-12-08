import { notFound } from "next/navigation";
import type { RouteKey } from "@/lib/route-links";

export function publishedRouteKey(params: { estado: string; municipio: string; nombre: string }): RouteKey {
  try {
    const key = {
      state: decodeURIComponent(params.estado),
      municipality: decodeURIComponent(params.municipio),
      name: decodeURIComponent(params.nombre),
    };
    return key;
  } catch {
    notFound();
  }
}
