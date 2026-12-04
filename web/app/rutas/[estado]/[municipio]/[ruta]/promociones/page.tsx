import Link from "next/link";
import { Suspense } from "react";
import { notFound, redirect } from "next/navigation";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { PromotionsPanel } from "@/components/views/route-detail/promotions-panel";
import { currentSession } from "@/server/auth/cookie";
import { routePromotions } from "@/server/db/experiences";

export const metadata = { title: "Promociones de la ruta · RutasVenezuela" };

type Props = PageProps<"/rutas/[estado]/[municipio]/[ruta]/promociones">;

function segment(value: string): string {
  try {
    return decodeURIComponent(value);
  } catch {
    notFound();
  }
}

async function Contents({ params }: Props) {
  const session = await currentSession();
  if (!session) redirect("/entrar");
  if (session.role !== "rol_visitante") redirect("/sin-permiso");
  const { estado, municipio, ruta } = await params;
  const key = { state: segment(estado), municipality: segment(municipio), name: segment(ruta) };
  const promotions = await routePromotions(session, key);
  if (promotions === null) notFound();
  return <AppShell role={session.role} user={{ name: "Mi cuenta" }}>
    <div className="grid gap-6">
      <Link href="/" className="w-fit text-sm font-medium text-accent hover:underline">Volver a elegir ruta</Link>
      <PageHeader title={key.name} description={key.municipality + " · " + key.state} />
      <PromotionsPanel promotions={promotions} />
    </div>
  </AppShell>;
}

export default function PromotionsPage(props: Props) {
  return <Suspense><Contents {...props} /></Suspense>;
}
