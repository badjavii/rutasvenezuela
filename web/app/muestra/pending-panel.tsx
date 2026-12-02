import { EmptyState } from "@/components/ui/empty-state";

// Lugar de una pestaña que implementa otro integrante (V04, V06…). Solo se usa en las
// muestras mientras esa pestaña no existe.
export function PendingPanel({ story, owner }: { story: string; owner: string }) {
  return (
    <div className="rounded-[12px] border border-dashed border-line bg-surface">
      <EmptyState title="Pestaña pendiente">
        La implementa {owner} ({story}). La muestra solo reserva su lugar.
      </EmptyState>
    </div>
  );
}
