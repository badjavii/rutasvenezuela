import { Suspense } from "react";
import Link from "next/link";
import { redirect } from "next/navigation";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { EmptyState } from "@/components/ui/empty-state";
import { buttonClass } from "@/components/ui/button";
import { Badge, type BadgeTone } from "@/components/ui/badge";
import { ReservationForm, CancellationForm } from "@/components/views/credentials/credential-form";
import { formatDateTime, formatBolivars } from "@/lib/format";
import type { Credential } from "@/lib/credentials";
import { currentSession } from "@/server/auth/cookie";
import { listCredentials, credentialOptions } from "@/server/db/credentials";

export const metadata = { title: "Mis credenciales · RutasVenezuela" };

const tones: Record<Credential["estado"], BadgeTone> = { emitido: "ok", cancelado: "crit", vencido: "warn", canjeado: "neutral" };

function credentialCard(item: Credential) {
  return <li key={item.codigo} className="min-w-0 rounded-card border border-line bg-surface p-5">
    <div className="flex flex-wrap items-center justify-between gap-2">
      <h2 className="text-lg font-semibold">{item.destino}</h2><Badge tone={tones[item.estado]} dot>{item.estado}</Badge>
    </div>
    <dl className="mt-4 grid grid-cols-2 gap-2 text-sm">
      <div className="col-span-2"><dt className="text-muted">Código de verificación</dt><dd className="break-all font-mono">{item.codigo}</dd></div>
      <div className="col-span-2"><dt className="text-muted">Visita programada</dt><dd>{formatDateTime(item.fecha)}</dd></div>
      <div><dt className="text-muted">Monto abonado</dt><dd>{formatBolivars(item.monto)}</dd></div>
      <div><dt className="text-muted">Beneficiarios</dt><dd>{item.beneficiarios}</dd></div>
      {item.experiencia && <div><dt className="text-muted">Promoción</dt><dd>{item.experiencia}</dd></div>}
    </dl>
    {item.estado === "emitido" && <Link className={buttonClass("ghost") + " mt-4"}
      href={"/mis-credenciales?" + new URLSearchParams({ cancelar: item.codigo })}>Cancelar credencial</Link>}
  </li>;
}

async function Contents({ searchParams }: PageProps<"/mis-credenciales">) {
  const session = await currentSession();
  if (!session) redirect("/entrar");
  if (session.role !== "rol_visitante") redirect("/sin-permiso");
  const params = await searchParams;
  const items = await listCredentials(session);
  let drawer = null;
  if (params.adquirir === "1") drawer = <ReservationForm options={await credentialOptions(session)} />;
  else if (params.cancelar) {
    function matches(item: Credential) { return item.codigo === params.cancelar && item.estado === "emitido"; }
    const item = items.find(matches);
    if (item) drawer = <CancellationForm code={item.codigo} destination={item.destino} />;
    else drawer = <p role="status" className="mt-4 text-muted">Esta credencial no está disponible para cancelar.</p>;
  }
  return <AppShell role={session.role} user={{ name: "Mi cuenta" }}>
    <PageHeader title="Mis credenciales" action={<Link className={buttonClass("primary")} href="/mis-credenciales?adquirir=1">Adquirir credencial</Link>} />
    {items.length === 0 && <div className="mt-6 rounded-card border border-line bg-surface"><EmptyState title="Todavía no tienes credenciales" /></div>}
    {items.length > 0 && <ul className="mt-6 grid gap-4 md:grid-cols-2">{items.map(credentialCard)}</ul>}
    {drawer}
  </AppShell>;
}

export default function CredentialsPage(props: PageProps<"/mis-credenciales">) {
  return <Suspense><Contents {...props} /></Suspense>;
}
