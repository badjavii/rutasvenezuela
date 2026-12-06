// Las listas paginadas leen una columna `item` por fila (total y página en dos consultas,
// sin subconsultas en el SELECT ni WITH).
import { describe, expect, it } from "vitest";
import { itemsOf } from "./rows";

function returnsTheItemOfEachRowInOrder(): void {
  expect(itemsOf<{ id: number }>([{ item: { id: 2 } }, { item: { id: 1 } }])).toEqual([{ id: 2 }, { id: 1 }]);
}

function returnsAnEmptyListWithoutRows(): void {
  expect(itemsOf([])).toEqual([]);
}

function describeItemsOf(): void {
  it("devuelve la columna item de cada fila en orden", returnsTheItemOfEachRowInOrder);
  it("devuelve una lista vacía si no hay filas", returnsAnEmptyListWithoutRows);
}

describe("itemsOf", describeItemsOf);
