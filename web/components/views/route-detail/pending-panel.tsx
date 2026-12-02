import { EmptyState } from "@/components/ui/empty-state";

// Lugar de una pestaña de V04 que implementa otro integrante. Solo se usa en la
// muestra (/muestra/v04) mientras esa pestaña no existe.
export function PendingPanel({ story, owner }: { story: string; owner: string }) {
  return (
    <div className="rounded-[12px] border border-dashed border-line bg-surface">
      <EmptyState title="Pestaña pendiente">
        La implementa {owner} ({story}). La muestra solo reserva su lugar.
      </EmptyState>
    </div>
  );
}
