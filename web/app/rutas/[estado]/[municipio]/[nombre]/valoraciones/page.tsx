import { Suspense } from "react";
import { notFound, redirect } from "next/navigation";
import { listHref, pageCount } from "@/components/data-table/list-links";
import { loadRoutePage, RouteFrame } from "../route-frame";
import { ReviewsPanel } from "@/components/views/route-detail/reviews-panel";
import { routeReviews } from "@/server/db/route-reviews";

export const metadata = { title: "Valoraciones de la ruta · RutasVenezuela" };
type Props = PageProps<"/rutas/[estado]/[municipio]/[nombre]/valoraciones">;

async function Contents({ params, searchParams }: Props) {
  const page = await loadRoutePage(params);
  const result = await routeReviews(page.session, page.key, await searchParams);
  if (!result) notFound();
  const path = page.basePath + "/valoraciones";
  const lastPage = pageCount(result.total, result.params.limit);
  if (result.params.page > lastPage) redirect(listHref(path, result.params, { page: lastPage }));
  return <RouteFrame page={page} active="valoraciones">
    <ReviewsPanel {...result} basePath={path} />
  </RouteFrame>;
}

export default function ReviewsPage(props: Props) {
  return <Suspense><Contents {...props} /></Suspense>;
}
