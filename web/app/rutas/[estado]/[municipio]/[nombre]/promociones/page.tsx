import { Suspense } from "react";
import { notFound } from "next/navigation";
import { loadRoutePage, RouteFrame } from "../route-frame";
import { PromotionsPanel } from "@/components/views/route-detail/promotions-panel";
import { routePromotions } from "@/server/db/experiences";

export const metadata = { title: "Promociones de la ruta · RutasVenezuela" };

type Props = PageProps<"/rutas/[estado]/[municipio]/[nombre]/promociones">;

async function Contents({ params }: Props) {
  const page = await loadRoutePage(params);
  const promotions = await routePromotions(page.session, page.key);
  if (promotions === null) notFound();
  return <RouteFrame page={page} active="promociones">
    <PromotionsPanel promotions={promotions} />
  </RouteFrame>;
}

export default function PromotionsPage(props: Props) {
  return <Suspense><Contents {...props} /></Suspense>;
}
