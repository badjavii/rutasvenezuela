import { Suspense } from "react";
import { notFound, redirect } from "next/navigation";
import { PublishedRoute, publishedRouteKey } from "@/components/views/route-detail/published-route";
import { PromotionsPanel } from "@/components/views/route-detail/promotions-panel";
import { currentSession } from "@/server/auth/cookie";
import { routePromotions } from "@/server/db/experiences";

export const metadata = { title: "Promociones de la ruta · RutasVenezuela" };

type Props = PageProps<"/rutas/[estado]/[municipio]/[ruta]/promociones">;

async function Contents({ params }: Props) {
  const session = await currentSession();
  if (!session) redirect("/entrar");
  if (session.role !== "rol_visitante") redirect("/sin-permiso");
  const key = publishedRouteKey(await params);
  const promotions = await routePromotions(session, key);
  if (promotions === null) notFound();
  return <PublishedRoute route={key} active="promociones"><PromotionsPanel promotions={promotions} /></PublishedRoute>;
}

export default function PromotionsPage(props: Props) {
  return <Suspense><Contents {...props} /></Suspense>;
}
