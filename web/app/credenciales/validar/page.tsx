import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { PageHeader } from "@/components/ui/page-header";
import { ValidationForm } from "@/components/views/credentials/validation-form";
import { requireViewSession } from "@/server/authenticated-view";

export const metadata = { title: "Validar y canjear credencial · RutasVenezuela" };

async function Contents() {
  const session = await requireViewSession(["rol_comercio", "rol_guia"]);
  return <AppShell role={session.role} user={{ name: "Mi cuenta" }}>
    <PageHeader title="Validar y canjear credencial" description="Introduce el código que te muestra el visitante para comprobar su reserva." />
    <ValidationForm />
  </AppShell>;
}

export default function ValidationPage() {
  return <Suspense><Contents /></Suspense>;
}
