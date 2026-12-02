import Link from "next/link";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import type { SequenceItem } from "@/components/forms/sequence-editor";
import { EmptyState } from "@/components/ui/empty-state";
import { Icon } from "@/components/ui/icon";
import { PageHeader } from "@/components/ui/page-header";
import { classNames } from "@/lib/class-names";
import { formatNumber } from "@/lib/format";
import type { FormAction } from "@/lib/form-state";
import type { RouteKey } from "@/lib/route-links";
import { RouteEditor } from "./route-editor";
import type { DynamicRouteDraft, Visibility } from "./route-editor";

// V07 · Mis rutas (HU-25). Lista las rutas dinámicas del visitante (privadas y
// públicas) y abre el editor para crear o modificar una. Editar y eliminar solo
// aparecen aquí, sobre las rutas propias; el gestor lo comprueba con
// fn_visitante_actual() de todos modos.

export interface MyRouteSummary {
  key: RouteKey;
  visibility: Visibility;
  landmarks: number;
  journeys: number;
}

export interface MyRoutesProps {
  basePath: string;
  routes: MyRouteSummary[];
  editing: DynamicRouteDraft | null;
  landmarkOptions: SequenceItem[];
  difficulties: string[];
  saveAction: FormAction;
  deleteAction: FormAction;
}

function sameKey(first: RouteKey, second: RouteKey): boolean {
  return first.state === second.state && first.municipality === second.municipality && first.name === second.name;
}

export function editHref(basePath: string, key: RouteKey): string {
  const search = new URLSearchParams({ estado: key.state, municipio: key.municipality, ruta: key.name });
  return basePath + "?" + search.toString();
}

function journeysLabel(count: number): string {
  if (count === 0) {
    return "Sin recorridos";
  }
  if (count === 1) {
    return "1 recorrido";
  }
  return formatNumber(count) + " recorridos";
}

function visibilityLabel(visibility: Visibility): string {
  if (visibility === "pública") {
    return "Pública";
  }
  return "Privada";
}

export function MyRoutes(props: MyRoutesProps) {
  const { basePath, routes, editing } = props;

  function renderRoute(route: MyRouteSummary) {
    let selected = false;
    if (editing !== null) {
      selected = sameKey(editing.key, route.key);
    }
    return (
      <li
        key={route.key.state + "|" + route.key.municipality + "|" + route.key.name}
        className={classNames(
          "flex items-start justify-between gap-3 rounded-[12px] border bg-surface p-3.5",
          selected && "border-accent-line shadow-[inset_3px_0_0_var(--color-accent)]",
          !selected && "border-line",
        )}
      >
        <div className="min-w-0">
          <h4 className="text-[14px] font-semibold">{route.key.name}</h4>
          <p className="mt-0.5 text-[12.5px] text-muted">
            {visibilityLabel(route.visibility)} · {route.landmarks} hitos · origen en {route.key.municipality}, {route.key.state}
          </p>
          <p className="mt-1 text-xs text-ink-2">{journeysLabel(route.journeys)}</p>
        </div>
        <div className="flex flex-none gap-0.5">
          <Link
            href={editHref(basePath, route.key)}
            title="Editar"
            aria-label={"Editar " + route.key.name}
            className="grid h-8 w-8 place-items-center rounded-lg text-muted hover:bg-side hover:text-ink"
          >
            <Icon name="pencil" size={16} />
          </Link>
          <ConfirmDelete
            itemLabel={route.key.name}
            description="Se elimina la ruta con sus hitos. Si ya tiene recorridos registrados no se puede eliminar, porque su historial se conserva."
            action={props.deleteAction}
            fields={{ ruta_estado: route.key.state, ruta_municipio: route.key.municipality, ruta_nombre: route.key.name }}
          />
        </div>
      </li>
    );
  }

  let editorKey = "nueva";
  if (editing !== null) {
    editorKey = editHref(basePath, editing.key);
  }

  return (
    <>
      <PageHeader title="Mis rutas" description="Arma tus propias rutas eligiendo hitos, orden y transporte. Solo tú puedes editarlas o eliminarlas." />
      <div className="mt-5 grid items-start gap-[22px] lg:grid-cols-[340px_minmax(0,1fr)]">
        <div className="grid gap-2.5">
          {routes.length === 0 && (
            <div className="rounded-[12px] border border-line bg-surface">
              <EmptyState title="Todavía no tienes rutas">Crea la primera con el editor.</EmptyState>
            </div>
          )}
          {routes.length > 0 && <ul className="grid gap-2.5">{routes.map(renderRoute)}</ul>}
          <Link
            href={basePath}
            className={classNames(
              "flex items-center gap-2 rounded-[12px] border border-dashed p-3.5 text-[14px] font-semibold",
              editing === null && "border-accent-line bg-accent-soft text-accent-2",
              editing !== null && "border-line text-ink-2 hover:bg-surface",
            )}
          >
            <Icon name="plus" size={16} />
            Nueva ruta
          </Link>
        </div>
        <RouteEditor
          key={editorKey}
          action={props.saveAction}
          route={editing}
          landmarkOptions={props.landmarkOptions}
          difficulties={props.difficulties}
          cancelHref={basePath}
        />
      </div>
    </>
  );
}
