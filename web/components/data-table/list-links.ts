import type { ListParams, SortDirection } from "@/server/lists";

// Enlaces de la tabla: búsqueda, orden y página viajan en la URL, así la tabla
// funciona como componente de servidor y el enlace se puede compartir.

export interface ListChange {
  query?: string;
  sort?: string;
  direction?: SortDirection;
  page?: number;
}

export function listHref(basePath: string, params: ListParams, change: ListChange): string {
  let query = params.query;
  if (change.query !== undefined) {
    query = change.query;
  }
  let sort = params.sort;
  if (change.sort !== undefined) {
    sort = change.sort;
  }
  let direction = params.direction;
  if (change.direction !== undefined) {
    direction = change.direction;
  }
  let page = params.page;
  if (change.page !== undefined) {
    page = change.page;
  }

  const search = new URLSearchParams(params.filters);
  if (query !== "") {
    search.set("q", query);
  }
  search.set("sort", sort);
  search.set("dir", direction);
  if (page > 1) {
    search.set("page", String(page));
  }
  return basePath + "?" + search.toString();
}

export function sortHref(basePath: string, params: ListParams, column: string): string {
  let direction: SortDirection = "asc";
  if (params.sort === column && params.direction === "asc") {
    direction = "desc";
  }
  return listHref(basePath, params, { sort: column, direction: direction, page: 1 });
}

export function pageCount(total: number, limit: number): number {
  return Math.max(1, Math.ceil(total / limit));
}
