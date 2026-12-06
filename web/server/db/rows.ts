// Las consultas de listas devuelven una columna `item` (jsonb) por fila; esto la saca.
export function itemsOf<Item>(rows: { item: unknown }[]): Item[] {
  return rows.map(itemOf) as Item[];
}

function itemOf(row: { item: unknown }): unknown {
  return row.item;
}
