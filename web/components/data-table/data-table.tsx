/**
 * @file data-table.tsx
 * @brief Tabla reutilizable con búsqueda, orden y paginación por URL.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */
import Link from "next/link";
import type { ReactNode } from "react";
import { EmptyState } from "@/components/ui/empty-state";
import { Icon } from "@/components/ui/icon";
import { classNames } from "@/lib/class-names";
import { formatNumber } from "@/lib/format";
import type { ListParams } from "@/server/lists";
import { listHref, pageCount, sortHref } from "./list-links";

// Tabla de los listados (contratos por capa: búsqueda, orden por columna y
// paginación). Es un componente de servidor: la búsqueda es un formulario GET y el
// orden y las páginas son enlaces. La página valida los parámetros con
// parseListParams y le pasa a la rutina del gestor la página ya filtrada y ordenada.

export interface DataColumn {
  key: string;
  label: string;
  sortable?: boolean;
  align?: "left" | "right";
}

export interface DataRow {
  id: string;
  cells: Record<string, ReactNode>;
}

export interface DataTableProps {
  basePath: string;
  params: ListParams;
  columns: DataColumn[];
  rows: DataRow[];
  total: number;
  itemLabel: string;
  searchPlaceholder: string;
  emptyTitle: string;
  emptyText?: string;
  filters?: ReactNode;
}

function alignClass(column: DataColumn): string {
  if (column.align === "right") {
    return "text-right";
  }
  return "text-left";
}

function SortIcon({ column, params }: { column: DataColumn; params: ListParams }) {
  if (params.sort !== column.key) {
    return <Icon name="sort" size={13} />;
  }
  if (params.direction === "asc") {
    return <Icon name="sort-asc" size={13} />;
  }
  return <Icon name="sort-desc" size={13} />;
}

function sortState(column: DataColumn, params: ListParams): "ascending" | "descending" | "none" {
  if (params.sort !== column.key) {
    return "none";
  }
  if (params.direction === "asc") {
    return "ascending";
  }
  return "descending";
}

function PageLink({ href, enabled, children }: { href: string; enabled: boolean; children: ReactNode }) {
  const base = "inline-flex h-8 items-center rounded-lg border border-line px-3 text-[13px] font-medium";
  if (!enabled) {
    return (
      <span aria-disabled="true" className={base + " cursor-not-allowed bg-surface text-faint"}>
        {children}
      </span>
    );
  }
  return (
    <Link href={href} className={base + " bg-surface text-ink hover:bg-side"}>
      {children}
    </Link>
  );
}

/**
 * Presenta filas y controles de listado; recibe total y filtros desde la capa superior.
 * @param props - Datos y acciones proporcionados por el componente contenedor.
 */
export function DataTable(props: DataTableProps) {
  const { basePath, params, columns, rows, total } = props;
  const pages = pageCount(total, params.limit);
  const from = Math.min(params.offset + 1, total);
  const to = params.offset + rows.length;

  function renderHeader(column: DataColumn) {
    if (!column.sortable) {
      return (
        <th key={column.key} scope="col" className={"px-3.5 py-3 font-medium " + alignClass(column)}>
          {column.label}
        </th>
      );
    }
    return (
      <th key={column.key} scope="col" aria-sort={sortState(column, params)} className={"px-3.5 py-3 font-medium " + alignClass(column)}>
        <Link
          href={sortHref(basePath, params, column.key)}
          className={classNames("inline-flex items-center gap-1 hover:text-ink", params.sort === column.key && "text-accent")}
        >
          {column.label}
          <SortIcon column={column} params={params} />
        </Link>
      </th>
    );
  }

  function renderRow(row: DataRow) {
    function renderCell(column: DataColumn) {
      return (
        <td key={column.key} className={"px-3.5 py-3 align-middle " + alignClass(column)}>
          {row.cells[column.key]}
        </td>
      );
    }
    return (
      <tr key={row.id} className="border-t border-line-2">
        {columns.map(renderCell)}
      </tr>
    );
  }

  return (
    <section className="mt-5">
      <form method="get" action={basePath} className="flex flex-wrap items-center gap-2.5 pb-3.5" role="search">
        <label className="relative w-full sm:w-80">
          <span className="sr-only">{props.searchPlaceholder}</span>
          <span className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-faint">
            <Icon name="search" size={16} />
          </span>
          <input
            type="search"
            name="q"
            defaultValue={params.query}
            maxLength={100}
            placeholder={props.searchPlaceholder}
            className="h-9 w-full rounded-[9px] border border-line bg-surface pl-9 pr-3 text-[13.5px] outline-none placeholder:text-faint focus:border-accent"
          />
        </label>
        <input type="hidden" name="sort" value={params.sort} />
        <input type="hidden" name="dir" value={params.direction} />
        {props.filters}
      </form>

      <div className="overflow-hidden rounded-[12px] border border-line bg-surface">
        {rows.length === 0 && (
          <EmptyState title={props.emptyTitle}>{props.emptyText}</EmptyState>
        )}
        {rows.length > 0 && (
          <div className="relative overflow-x-auto">
            <table className="w-full border-collapse text-[13.5px]">
              <thead className="bg-paper text-[12.5px] text-muted">
                <tr>{columns.map(renderHeader)}</tr>
              </thead>
              <tbody>{rows.map(renderRow)}</tbody>
            </table>
          </div>
        )}
        <div className="flex flex-wrap items-center justify-between gap-2 border-t border-line-2 px-3.5 py-2.5 text-[12.5px] text-muted">
          <span>
            {rows.length > 0 && (
              <>
                {formatNumber(from)}–{formatNumber(to)} de {formatNumber(total)} {props.itemLabel}
              </>
            )}
            {rows.length === 0 && <>0 {props.itemLabel}</>}
          </span>
          <div className="flex items-center gap-1.5">
            <PageLink href={listHref(basePath, params, { page: params.page - 1 })} enabled={params.page > 1}>
              Anterior
            </PageLink>
            <span className="px-1">
              Página {params.page} de {pages}
            </span>
            <PageLink href={listHref(basePath, params, { page: params.page + 1 })} enabled={params.page < pages}>
              Siguiente
            </PageLink>
          </div>
        </div>
      </div>
    </section>
  );
}
