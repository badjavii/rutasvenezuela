import type { ListParams } from "@/server/lists";

// Datos de ejemplo de las muestras (/muestra): solo desarrollo.

// Búsqueda, orden y página en memoria, como lo haría la rutina con WHERE, ORDER BY,
// LIMIT y OFFSET.
export function samplePage<Row>(
  rows: Row[],
  params: ListParams,
  text: (row: Row) => string,
  sortValue: (row: Row, column: string) => string | number,
): { rows: Row[]; total: number } {
  const needle = params.query.toLowerCase();
  function matches(row: Row): boolean {
    return text(row).toLowerCase().includes(needle);
  }
  function compare(left: Row, right: Row): number {
    const first = sortValue(left, params.sort);
    const second = sortValue(right, params.sort);
    if (typeof first === "number" && typeof second === "number") {
      return first - second;
    }
    return String(first).localeCompare(String(second), "es");
  }
  const filtered = rows.filter(matches).sort(compare);
  if (params.direction === "desc") {
    filtered.reverse();
  }
  return { rows: filtered.slice(params.offset, params.offset + params.limit), total: filtered.length };
}
