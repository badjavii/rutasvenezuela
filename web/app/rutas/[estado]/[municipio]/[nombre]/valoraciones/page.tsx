import { Suspense } from "react";
import { notFound, redirect } from "next/navigation";
import { listHref, pageCount } from "@/components/data-table/list-links";
import { PublishedRoute, publishedRouteKey } from "@/components/views/route-detail/published-route";
import { ReviewsPanel } from "@/components/views/route-detail/reviews-panel";
import { routeHref } from "@/lib/route-links";
import { loadRouteDetail } from "@/server/repositories/route-detail";
import { requireViewSession } from "@/server/authenticated-view";
import { routeReviews } from "@/server/db/route-reviews";

export const metadata = { title: "Valoraciones de la ruta · RutasVenezuela" };
type Props = PageProps<"/rutas/[estado]/[municipio]/[nombre]/valoraciones">;

async function Contents({ params, searchParams }: Props) {
  const session = await requireViewSession(["rol_visitante"]);
  const key = publishedRouteKey(await params);
  const filters = await searchParams;
  const [detail, result] = await Promise.all([loadRouteDetail(session, key), routeReviews(session, key, filters)]);
  if (detail === null || !result) notFound();
  const path = routeHref(key) + "/valoraciones";
  const lastPage = pageCount(result.total, result.params.limit);
  if (result.params.page > lastPage) redirect(listHref(path, result.params, { page: lastPage }));
  return <PublishedRoute session={session} detail={detail} active="valoraciones">
    <ReviewsPanel {...result} basePath={path} />
  </PublishedRoute>;
}

export default function ReviewsPage(props: Props) {
  return <Suspense><Contents {...props} /></Suspense>;
}
