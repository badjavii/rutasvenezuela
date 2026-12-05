import { DataTable, type DataColumn, type DataRow } from "@/components/data-table/data-table";
import { Badge } from "@/components/ui/badge";
import { formatDate } from "@/lib/format";
import { reviewLabels, type RouteReview } from "@/lib/route-reviews";
import type { ListParams } from "@/server/lists";

function column([key, label]: [string, string]): DataColumn {
  return { key, label, sortable: true };
}
const columns = Object.entries(reviewLabels).map(column);

function hiddenFilter([name, value]: [string, string]) {
  return <input key={name} type="hidden" name={name} value={value} />;
}

function reviewRow(item: RouteReview): DataRow {
  let verification = <Badge tone="neutral">Sin verificar</Badge>;
  if (item.recorrido_verificado) verification = <Badge tone="ok">Verificado</Badge>;
  return {
    id: item.codigo_resena,
    cells: {
      fecha_emision: <time dateTime={item.fecha_emision} className="whitespace-nowrap">{formatDate(item.fecha_emision)}</time>,
      autor: item.autor,
      calificacion: item.calificacion + " / 5",
      indice_seguridad: item.indice_seguridad + " / 5",
      opinion_textual: <span className="whitespace-pre-wrap break-words">{item.opinion_textual}</span>,
      recorrido_verificado: verification,
    },
  };
}

export function ReviewsPanel({ items, total, params, basePath }: {
  items: RouteReview[]; total: number; params: ListParams; basePath: string;
}) {
  let empty = "Esta ruta todavía no tiene valoraciones.";
  if (params.query) empty = "Ninguna valoración coincide con la búsqueda.";
  return <section aria-label="Valoraciones de la ruta">
    <DataTable basePath={basePath} params={params} columns={columns} rows={items.map(reviewRow)}
      total={total} itemLabel="valoraciones" searchPlaceholder="Buscar por visitante u opinión" emptyTitle={empty}
      filters={Object.entries(params.filters ?? {}).map(hiddenFilter)} />
  </section>;
}
