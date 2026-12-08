/**
 * @file actors-views.tsx
 * @brief Marco de pestañas de administración de actores V18.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */
import Link from "next/link";
import type { ReactNode } from "react";
import { DataTable } from "@/components/data-table/data-table";
import type { DataColumn, DataRow } from "@/components/data-table/data-table";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import { Drawer } from "@/components/forms/drawer";
import type { PickerOption } from "@/components/forms/multi-picker";
import { buttonClass } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { PageHeader } from "@/components/ui/page-header";
import { TabLinks } from "@/components/ui/tab-links";
import type { TabLink } from "@/components/ui/tab-links";
import { formatBolivars } from "@/lib/format";
import type { FormAction } from "@/lib/form-state";
import { guideActivity } from "@/lib/guide-activity";
import type { GuideActivityCounts } from "@/lib/guide-activity";
import { encodeGuideKey } from "@/lib/guide-key";
import type { GuideKey } from "@/lib/guide-key";
import type { ListParams } from "@/server/lists";
import { GuideForm } from "./guide-form";
import type { GuideDraft } from "./guide-form";

// V18 · Actores, del administrador: una pestaña por tipo de cuenta, cada una en su ruta.
// Visitantes (HU-09), comercios (HU-30), instituciones (HU-31) y funcionarios (HU-26)
// son de Valeria y Javier; aquí está la de guías (HU-29). Registrar y editar abren un
// panel lateral con ?registrar=1 o ?editar=<clave>.

export type ActorsTab = "visitantes" | "guias" | "comercios" | "instituciones" | "funcionarios";

const TABS: { tab: ActorsTab; label: string; path: string }[] = [
  { tab: "visitantes", label: "Visitantes", path: "" },
  { tab: "guias", label: "Guías", path: "/guias" },
  { tab: "comercios", label: "Comercios", path: "/comercios" },
  { tab: "instituciones", label: "Instituciones", path: "/instituciones" },
  { tab: "funcionarios", label: "Funcionarios", path: "/funcionarios" },
];

/**
 * Construye el enlace a una pestaña de administración de actores.
 */
export function actorsTabHref(basePath: string, tab: ActorsTab): string {
  for (const item of TABS) {
    if (item.tab === tab) {
      return basePath + item.path;
    }
  }
  return basePath;
}

export interface ActorsHeaderProps {
  basePath: string;
  active: ActorsTab;
  counts: Partial<Record<ActorsTab, number>>;
  action?: ReactNode;
}

/**
 * Renderiza el encabezado compartido y las pestañas de actores.
 */
export function ActorsHeader({ basePath, active, counts, action }: ActorsHeaderProps) {
  const tabs: TabLink[] = [];
  for (const item of TABS) {
    let count = null;
    const value = counts[item.tab];
    if (value !== undefined) {
      count = value;
    }
    tabs.push({ id: item.tab, label: item.label, href: basePath + item.path, count: count });
  }
  return (
    <>
      <PageHeader title="Actores" description="Cuentas de quienes usan la plataforma. Una misma persona puede tener más de un rol." action={action} />
      <div className="mt-4">
        <TabLinks tabs={tabs} active={active} label="Tipos de cuenta" />
      </div>
    </>
  );
}

// ---------- Guías ----------

export interface GuideRow {
  key: GuideKey;
  accreditation: string;
  years: number;
  specialties: string[];
  languages: string[];
  hourlyRate: number;
  zone: string[];
  activity: GuideActivityCounts;
}

export interface GuidesViewProps {
  basePath: string;
  counts: Partial<Record<ActorsTab, number>>;
  params: ListParams;
  rows: GuideRow[];
  total: number;
  drawer: { guide: GuideDraft | null } | null;
  municipalities: PickerOption[];
  saveAction: FormAction;
  deleteAction: FormAction;
}

const GUIDE_COLUMNS: DataColumn[] = [
  { key: "rtn", label: "Guía (RTN)", sortable: true },
  { key: "licencia", label: "Licencia", sortable: true },
  { key: "perfil", label: "Especialidades e idiomas" },
  { key: "zona", label: "Zona" },
  { key: "tarifa", label: "Tarifa", sortable: true, align: "right" },
  { key: "actividad", label: "Actividad" },
  { key: "acciones", label: "Acciones", align: "right" },
];

function rtnLabel(key: GuideKey): string {
  return "RTN " + key.rtn;
}

function editHref(path: string, value: string): string {
  return path + "?" + new URLSearchParams({ editar: value }).toString();
}

function BlockedDelete({ reason }: { reason: string }) {
  return (
    <span title={reason} className="grid h-8 w-8 cursor-not-allowed place-items-center rounded-lg text-faint">
      <Icon name="trash" size={16} />
      <span className="sr-only">No se puede eliminar: {reason}</span>
    </span>
  );
}

export function GuidesView(props: GuidesViewProps) {
  const path = actorsTabHref(props.basePath, "guias");

  function toRow(guide: GuideRow): DataRow {
    const value = encodeGuideKey(guide.key);
    const label = rtnLabel(guide.key);
    const activity = guideActivity(guide.activity);
    let remove = (
      <ConfirmDelete
        itemLabel={label}
        description="Se elimina el guía con su cuenta, sus idiomas, sus especialidades y su zona."
        action={props.deleteAction}
        fields={{ guia: value }}
      />
    );
    if (activity.blockers !== null) {
      remove = <BlockedDelete reason={"Tiene " + activity.blockers + ". Su historial se conserva."} />;
    }
    return {
      id: value,
      cells: {
        rtn: (
          <span className="block min-w-[11rem] font-medium">
            <span className="num whitespace-nowrap">{label}</span>
            <span className="block text-xs font-normal text-muted">
              {guide.accreditation} · {guide.years} años
            </span>
          </span>
        ),
        licencia: <span className="num whitespace-nowrap text-[13px]">{guide.key.license}</span>,
        perfil: (
          <span className="block min-w-[10rem] text-[13px]">
            {guide.specialties.join(", ")}
            <span className="block text-xs text-muted">{guide.languages.join(", ")}</span>
          </span>
        ),
        zona: <span className="text-[13px] text-muted">{guide.zone.join(" · ")}</span>,
        tarifa: <span className="num whitespace-nowrap">{formatBolivars(guide.hourlyRate)}/h</span>,
        actividad: <span className="text-[13px] text-muted">{activity.summary}</span>,
        acciones: (
          <span className="flex justify-end gap-0.5">
            <Link
              href={editHref(path, value)}
              scroll={false}
              title="Ver y editar"
              aria-label={"Ver y editar " + label}
              className="grid h-8 w-8 place-items-center rounded-lg text-muted hover:bg-side hover:text-ink"
            >
              <Icon name="pencil" size={16} />
            </Link>
            {remove}
          </span>
        ),
      },
    };
  }

  let drawer = null;
  if (props.drawer !== null) {
    let title = "Registrar guía o baquiano";
    if (props.drawer.guide !== null) {
      title = rtnLabel(props.drawer.guide.key);
    }
    drawer = (
      <Drawer title={title} description="Entra con su RTN, su código de licencia y su contraseña." closeHref={path}>
        <GuideForm action={props.saveAction} guide={props.drawer.guide} municipalities={props.municipalities} />
      </Drawer>
    );
  }

  const register = (
    <Link href={path + "?registrar=1"} scroll={false} className={buttonClass("primary")}>
      <Icon name="plus" size={16} />
      Registrar guía
    </Link>
  );

  return (
    <>
      <ActorsHeader basePath={props.basePath} active="guias" counts={props.counts} action={register} />
      <DataTable
        basePath={path}
        params={props.params}
        columns={GUIDE_COLUMNS}
        rows={props.rows.map(toRow)}
        total={props.total}
        itemLabel="guías"
        searchPlaceholder="Buscar por RTN o licencia"
        emptyTitle="No hay guías con ese RTN o licencia"
        emptyText="Prueba con otra búsqueda o registra al guía."
      />
      {drawer}
    </>
  );
}
