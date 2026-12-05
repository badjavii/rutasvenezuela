/**
 * @file territory-view.tsx
 * @author Javier Otero
 * @brief Vista jerárquica de estados, municipios y parroquias.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */
import Link from "next/link";
import { DataTable } from "@/components/data-table/data-table";
import type { DataColumn, DataRow } from "@/components/data-table/data-table";
import { Drawer } from "@/components/forms/drawer";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import { PageHeader } from "@/components/ui/page-header";
import { Callout } from "@/components/ui/callout";
import { Icon } from "@/components/ui/icon";
import { buttonClass } from "@/components/ui/button";
import type { FormAction } from "@/lib/form-state";
import type { ListParams } from "@/server/lists";
import { encodeKeyParts } from "@/lib/key-parts";
import { TerritoryForm } from "./territory-form";
import type { ParentOption } from "./territory-form";

export interface TerritoryViewRow { parts: string[]; blocked: string; }
export interface TerritoryViewProps {
  live?: boolean;
  rootPath: string;
  basePath: string;
  parent: string[];
  rows: TerritoryViewRow[];
  total: number;
  params: ListParams;
  options: ParentOption[];
  drawer: { row: TerritoryViewRow | null } | null;
  saveAction: FormAction;
  deleteAction: FormAction;
}
const COLUMNS: DataColumn[] = [
  { key: "name", label: "Nombre", sortable: true },
  { key: "dependency", label: "Dependencias" },
  { key: "actions", label: "Acciones", align: "right" },
];
/**
 * Construye la URL de la división territorial codificando cada componente.
 */
export function territoryPath(root: string, parts: string[]): string {
  return [root, ...parts.map(encodeURIComponent)].join("/");
}
function levelLabel(depth: number): string {
  if (depth === 1) return "estado";
  if (depth === 2) return "municipio";
  return "parroquia";
}

/**
 * Presenta la navegación jerárquica, lista y acciones del catálogo territorial.
 * @param props - Datos y acciones proporcionados por el componente contenedor.
 */
export function TerritoryView(props: TerritoryViewProps) {
  const depth = props.parent.length + 1;
  const singular = levelLabel(depth);
  let plural = "estados";
  if (depth === 2) plural = "municipios";
  if (depth === 3) plural = "parroquias";
  let description = "Catálogo de estados, municipios y parroquias de Venezuela.";
  if (props.parent.length > 0) description = "Divisiones de " + props.parent.join(" / ") + ".";
  function breadcrumb(part: string, index: number) {
    return <Link key={index} className="text-accent hover:underline" href={territoryPath(props.rootPath, props.parent.slice(0, index + 1))}>{part}</Link>;
  }
  function toRow(row: TerritoryViewRow): DataRow {
    const key = encodeKeyParts(row.parts);
    const name = row.parts[depth - 1];
    let nameCell = <span className="font-medium">{name}</span>;
    if (depth < 3) {
      nameCell = <Link className="font-medium text-accent hover:underline" href={territoryPath(props.rootPath, row.parts)}>{name} <Icon name="chevron-right" size={14} /></Link>;
    }
    let dependency = <span className="text-muted">Sin dependencias en la muestra</span>;
    if (props.live) dependency = <span className="text-muted">El gestor valida al eliminar</span>;
    if (row.blocked !== "") dependency = <span className="text-muted">{row.blocked}</span>;
    return { id: key, cells: {
      name: nameCell,
      dependency: dependency,
      actions: <div className="flex justify-end gap-1">
        <Link href={props.basePath + "?" + new URLSearchParams({ editar: key }).toString()} scroll={false} title="Editar" aria-label={"Editar " + name} className="grid h-8 w-8 place-items-center rounded-lg text-muted hover:bg-side hover:text-ink"><Icon name="pencil" size={16} /></Link>
        <ConfirmDelete itemLabel={name} description="El gestor comprueba las dependencias antes de eliminar." action={props.deleteAction} fields={{ key: key, depth: String(depth) }} />
      </div>
    }};
  }
  let panel = null;
  if (props.drawer !== null) {
    const row = props.drawer.row;
    let name = "";
    let oldKey = "";
    let parent = encodeKeyParts(props.parent);
    let title = "Registrar " + singular;
    if (row !== null) {
      name = row.parts[depth - 1];
      oldKey = encodeKeyParts(row.parts);
      parent = encodeKeyParts(row.parts.slice(0, -1));
      title = "Editar " + name;
    }
    panel = <Drawer title={title} closeHref={props.basePath}><TerritoryForm key={oldKey || "new"} action={props.saveAction} depth={depth} name={name} oldKey={oldKey} parent={parent} options={props.options} /></Drawer>;
  }
  return <>
    <PageHeader title="Territorio" description={description} action={<Link href={props.basePath + "?registrar=1"} scroll={false} className={buttonClass("primary")}><Icon name="plus" size={16} /> Registrar {singular}</Link>} />
    <div className="mt-4 flex flex-wrap items-center gap-2 text-[13px]" aria-label="Ruta territorial">
      <Link href={props.rootPath} className="text-accent hover:underline">Estados</Link>
      {props.parent.map(breadcrumb)}
    </div>
    {!props.live && <div className="mt-4"><Callout tone="info">Muestra de desarrollo: datos y respuestas simulados, sin conexión al gestor.</Callout></div>}
    <DataTable basePath={props.basePath} params={props.params} columns={COLUMNS} rows={props.rows.map(toRow)} total={props.total} itemLabel={plural} searchPlaceholder={"Buscar " + singular} emptyTitle={"No hay " + plural} emptyText="Prueba otra búsqueda o registra una división." />
    {panel}
  </>;
}
