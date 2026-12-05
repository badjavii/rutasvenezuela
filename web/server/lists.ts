/**
 * @file lists.ts
 * @brief Lectura y normalización de parámetros de búsqueda, orden y paginación.
 */
import "server-only";

// Parámetros de un listado tabular (búsqueda, orden y paginación). Los contratos por
// capa piden que la aplicación los valide antes de llamar a la rutina: la columna de
// orden sale de una lista blanca y la página es un entero positivo.

export type SortDirection = "asc" | "desc";

export interface ListConfig {
  sortable: readonly string[];
  defaultSort: string;
  pageSize: number;
}

export interface ListParams {
  filters?: Record<string, string>;
  query: string;
  sort: string;
  direction: SortDirection;
  page: number;
  limit: number;
  offset: number;
}

export type RawSearchParams = Record<string, string | string[] | undefined>;

const MAX_QUERY_LENGTH = 100;
const MAX_PAGE = 100000;

// Primer valor de un parámetro de la URL; Next.js entrega un arreglo si se repite.
/**
 * Obtiene el primer valor del parámetro recibido.
 */
export function firstValue(value: string | string[] | undefined): string {
  if (value === undefined) {
    return "";
  }
  if (Array.isArray(value)) {
    if (value.length === 0) {
      return "";
    }
    return value[0];
  }
  return value;
}

function parseQuery(value: string): string {
  const collapsed = value.trim().split(/\s+/).join(" ");
  return collapsed.slice(0, MAX_QUERY_LENGTH);
}

function parseSort(value: string, config: ListConfig): string {
  if (config.sortable.includes(value)) {
    return value;
  }
  return config.defaultSort;
}

function parseDirection(value: string): SortDirection {
  if (value === "desc") {
    return "desc";
  }
  return "asc";
}

function parsePage(value: string): number {
  if (!/^[0-9]{1,6}$/.test(value)) {
    return 1;
  }
  const page = Number(value);
  if (page < 1 || page > MAX_PAGE) {
    return 1;
  }
  return page;
}

/**
 * Normaliza filtros y paginación con las columnas permitidas.
 */
export function parseListParams(raw: RawSearchParams, config: ListConfig): ListParams {
  const page = parsePage(firstValue(raw.page));
  return {
    query: parseQuery(firstValue(raw.q)),
    sort: parseSort(firstValue(raw.sort), config),
    direction: parseDirection(firstValue(raw.dir)),
    page: page,
    limit: config.pageSize,
    offset: (page - 1) * config.pageSize,
  };
}
