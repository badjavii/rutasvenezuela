import { Suspense } from "react";
import { notFound } from "next/navigation";
import { PublishedRoute, publishedRouteKey } from "@/components/views/route-detail/published-route";
import { PromotionsPanel } from "@/components/views/route-detail/promotions-panel";
import { loadRouteDetail } from "@/server/repositories/route-detail";
import { requireViewSession } from "@/server/authenticated-view";
import { routePromotions } from "@/server/db/experiences";

export const metadata = { title: "Promociones de la ruta · RutasVenezuela" };

type Props = PageProps<"/rutas/[estado]/[municipio]/[nombre]/promociones">;

async function Contents({ params }: Props) {
  const session = await requireViewSession(["rol_visitante"]);
  const key = publishedRouteKey(await params);
  const [detail, promotions] = await Promise.all([loadRouteDetail(session, key), routePromotions(session, key)]);
  if (detail === null || promotions === null) notFound();
  return <PublishedRoute session={session} detail={detail} active="promociones">
    <PromotionsPanel promotions={promotions} />
  </PublishedRoute>;
}

export default function PromotionsPage(props: Props) {
  return <Suspense><Contents {...props} /></Suspense>;
}
