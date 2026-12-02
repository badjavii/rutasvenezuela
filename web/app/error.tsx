"use client";

import { buttonClass } from "@/components/ui/button";

// Error inesperado al mostrar una vista. No muestra el detalle: puede traer datos del
// servidor (contrato de seguridad). Los errores de negocio del gestor no llegan aquí:
// cada formulario los muestra en su lugar.
export default function ErrorPage({ retry }: { error: unknown; retry: () => void }) {
  function handleRetry(): void {
    retry();
  }

  return (
    <main className="flex flex-1 flex-col items-center justify-center gap-4 p-8 text-center">
      <h1 className="text-2xl font-semibold tracking-tight">No se pudo mostrar esta vista</h1>
      <p className="max-w-md text-muted">Ocurrió un error inesperado. Inténtalo de nuevo; si sigue pasando, avisa al administrador.</p>
      <button type="button" onClick={handleRetry} className={buttonClass("ghost")}>
        Intentar de nuevo
      </button>
    </main>
  );
}
