/**
 * @file institutions-view.tsx
 * @author Javier Otero
 * @brief Pestaña administrativa de instituciones de V18.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */
import Link from "next/link";
import { DataTable } from "@/components/data-table/data-table";
import type { DataColumn, DataRow } from "@/components/data-table/data-table";
import { Drawer } from "@/components/forms/drawer";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import type { PickerOption } from "@/components/forms/multi-picker";
import { Badge } from "@/components/ui/badge";
import { Callout } from "@/components/ui/callout";
import { Icon } from "@/components/ui/icon";
import { buttonClass } from "@/components/ui/button";
import type { ListParams } from "@/server/lists";
import type { FormAction } from "@/lib/form-state";
import { ActorsHeader, actorsTabHref } from "./actors-views";
import type { ActorsTab } from "./actors-views";
import { InstitutionForm } from "./institution-form";
import type { InstitutionViewRow } from "./institution-form";

interface Props {
  live?: boolean;
  basePath: string;
  counts: Partial<Record<ActorsTab, number>>;
  rows: InstitutionViewRow[];
  total: number;
  params: ListParams;
  options: PickerOption[];
  drawer: { institution: InstitutionViewRow | null } | null;
  saveAction: FormAction;
  deleteAction: FormAction;
}
const COLUMNS: DataColumn[] = [
  { key: "name", label: "Institución", sortable: true },
  { key: "level", label: "Nivel", sortable: true },
  { key: "competence", label: "Competencia" },
  { key: "liaison", label: "Funcionario enlace" },
  { key: "actions", label: "Acciones", align: "right" },
];

/**
 * Presenta el listado de instituciones y delega las operaciones en acciones de aplicación.
 * @param props - Datos y acciones proporcionados por el componente contenedor.
 */
export function InstitutionsView(props: Props) {
  const path = actorsTabHref(props.basePath, "instituciones");
  function renderMunicipality(parts: string[]) {
    return <span key={JSON.stringify(parts)} className="block text-xs text-muted">{parts[1]} · {parts[0]}</span>;
  }
  function toRow(row: InstitutionViewRow): DataRow {
    const href = path + "?" + new URLSearchParams({ editar: row.rif }).toString();
    return { id: row.rif, cells: {
      name: <Link href={href} scroll={false} className="font-medium text-accent hover:underline">{row.name}<span className="num block text-xs font-normal text-muted">{row.rif}</span></Link>,
      level: <Badge tone="neutral">{row.level}</Badge>,
      competence: <div>{row.municipalities.map(renderMunicipality)}</div>,
      liaison: row.liaison,
      actions: <div className="flex justify-end gap-1">
        <Link href={href} scroll={false} aria-label={"Editar " + row.name} title="Editar" className="grid h-8 w-8 place-items-center rounded-lg text-muted hover:bg-side hover:text-ink"><Icon name="pencil" size={16} /></Link>
        <ConfirmDelete itemLabel={row.name} description="El gestor comprueba que no tenga funcionarios asociados." action={props.deleteAction} fields={{ rif: row.rif }} />
      </div>
    }};
  }
  let panel = null;
  if (props.drawer !== null) {
    let title = "Registrar institución";
    let key = "new";
    if (props.drawer.institution !== null) {
      title = "Editar " + props.drawer.institution.name;
      key = props.drawer.institution.rif;
    }
    panel = <Drawer title={title} closeHref={path}><InstitutionForm live={props.live} key={key} institution={props.drawer.institution} options={props.options} action={props.saveAction} /></Drawer>;
  }
  return <>
    <ActorsHeader basePath={props.basePath} active="instituciones" counts={props.counts} action={<Link href={path + "?registrar=1"} scroll={false} className={buttonClass("primary")}><Icon name="plus" size={16} /> Registrar institución</Link>} />
    {!props.live && <div className="mt-4"><Callout tone="info">Muestra de desarrollo: instituciones y datos ficticios. No se guardan cuentas.</Callout></div>}
    <DataTable basePath={path} params={props.params} columns={COLUMNS} rows={props.rows.map(toRow)} total={props.total} itemLabel="instituciones" searchPlaceholder="Buscar institución" emptyTitle="No hay instituciones" emptyText="Prueba otra búsqueda o registra una institución." />
    {panel}
  </>;
}
