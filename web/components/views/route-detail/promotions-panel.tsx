import type { RoutePromotion } from "@/lib/experiences";
import { formatBolivars, formatNumber } from "@/lib/format";
import { EmptyState } from "@/components/ui/empty-state";
import { Badge } from "@/components/ui/badge";

function promotionCard(item: RoutePromotion) {
  return (
    <li key={JSON.stringify([item.titulo, item.fecha_activacion])} className="rounded-card border border-line bg-surface p-5">
      <h3 className="break-words text-lg font-semibold">{item.titulo}</h3>
      <p className="mt-1 break-words text-sm text-ink-2">{item.descripcion}</p>
      <dl className="mt-4 flex flex-wrap gap-x-7 gap-y-3 text-sm">
        <div><dt className="text-muted">Precio total</dt><dd className="num font-semibold">{formatBolivars(item.precio_total)}</dd></div>
        <div><dt className="text-muted">Descuento</dt><dd className="num">{formatNumber(item.porcentaje_descuento)} %</dd></div>
        <div><dt className="text-muted">Cupo por grupo</dt><dd className="num">{formatNumber(item.cupo_maximo)}</dd></div>
        {item.codigo_promocional && <div><dt className="text-muted">Código promocional</dt><dd><Badge tone="line">{item.codigo_promocional}</Badge></dd></div>}
      </dl>
    </li>
  );
}

export function PromotionsPanel({ promotions }: { promotions: RoutePromotion[] }) {
  return <section aria-labelledby="promociones">
    <h2 id="promociones" className="mb-4 text-lg font-semibold">Promociones vigentes</h2>
    {promotions.length > 0 && <ul className="grid gap-4 md:grid-cols-2">{promotions.map(promotionCard)}</ul>}
    {promotions.length === 0 && <div className="rounded-card border border-line bg-surface">
      <EmptyState title="Esta ruta no tiene promociones vigentes." />
    </div>}
  </section>;
}
