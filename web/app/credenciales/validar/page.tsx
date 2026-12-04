import { Suspense } from "react";
import { redirect } from "next/navigation";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { ValidationForm } from "@/components/views/credentials/validation-form";
import { currentSession } from "@/server/auth/cookie";

export const metadata = { title: "Validar y canjear credencial · RutasVenezuela" };

async function Contents() {
  const session = await currentSession();
  if (!session) redirect("/entrar");
  if (session.role !== "rol_comercio" && session.role !== "rol_guia") redirect("/sin-permiso");
  return <AppShell role={session.role} user={{ name: "Mi cuenta" }}>
    <PageHeader title="Validar y canjear credencial" description="Introduce el código que te muestra el visitante para comprobar su reserva." />
    <ValidationForm />
  </AppShell>;
}

export default function ValidationPage() {
  return <Suspense><Contents /></Suspense>;
}
