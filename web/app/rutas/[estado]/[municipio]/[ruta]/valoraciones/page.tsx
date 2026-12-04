import { Suspense } from "react";
import { notFound, redirect } from "next/navigation";
import { listHref, pageCount } from "@/components/data-table/list-links";
import { PublishedRoute, publishedRouteKey } from "@/components/views/route-detail/published-route";
import { ReviewsPanel } from "@/components/views/route-detail/reviews-panel";
import { routeHref } from "@/lib/route-links";
import { currentSession } from "@/server/auth/cookie";
import { routeReviews } from "@/server/db/route-reviews";

export const metadata = { title: "Valoraciones de la ruta · RutasVenezuela" };
type Props = PageProps<"/rutas/[estado]/[municipio]/[ruta]/valoraciones">;

async function Contents({ params, searchParams }: Props) {
  const session = await currentSession();
  if (!session) redirect("/entrar");
  if (session.role !== "rol_visitante") redirect("/sin-permiso");
  const key = publishedRouteKey(await params);
  const result = await routeReviews(session, key, await searchParams);
  if (!result) notFound();
  const path = routeHref(key) + "/valoraciones";
  const lastPage = pageCount(result.total, result.params.limit);
  if (result.params.page > lastPage) redirect(listHref(path, result.params, { page: lastPage }));
  return <PublishedRoute route={key} active="valoraciones">
    <ReviewsPanel {...result} basePath={path} />
  </PublishedRoute>;
}

export default function ReviewsPage(props: Props) {
  return <Suspense><Contents {...props} /></Suspense>;
}
