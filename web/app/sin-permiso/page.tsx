import type { Metadata } from "next";
import Link from "next/link";
import { buttonClass } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";

export const metadata: Metadata = { title: "Sin permiso · RutasVenezuela" };

// Destino cuando el rol de la sesión no corresponde a la vista. Mostrar o esconder
// una vista no es la seguridad: el gestor rechaza la operación de todos modos.
export default function ForbiddenPage() {
  return (
    <main className="flex flex-1 flex-col items-center justify-center gap-4 p-8 text-center">
      <span className="grid h-11 w-11 place-items-center rounded-full bg-track text-ink-2">
        <Icon name="lock" />
      </span>
      <h1 className="text-2xl font-semibold tracking-tight">Tu rol no tiene acceso a esta vista</h1>
      <p className="max-w-md text-muted">Entra con la cuenta del rol que corresponde. Cada identificador abre la cuenta de un solo actor.</p>
      <Link href="/" className={buttonClass("ghost")}>
        Volver al inicio
      </Link>
    </main>
  );
}
