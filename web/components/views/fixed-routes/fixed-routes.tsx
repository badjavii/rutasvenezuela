import Link from "next/link";
import type { PickerOption } from "@/components/forms/multi-picker";
import type { SequenceItem } from "@/components/forms/sequence-editor";
import { buttonClass } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { PageHeader } from "@/components/ui/page-header";
import { classNames } from "@/lib/class-names";
import type { FormAction } from "@/lib/form-state";
import { routeEditHref } from "@/lib/route-links";
import type { RouteKey } from "@/lib/route-links";
import { FixedRouteEditor } from "./fixed-route-editor";
import type { FixedRouteDraft } from "./fixed-route-editor";

// V17 · Rutas fijas (HU-17 y HU-28), del administrador. A la izquierda las rutas
// fijas con búsqueda por nombre; a la derecha el editor de la elegida o de una nueva.

export interface FixedRouteSummary {
  key: RouteKey;
  steps: number;
  guides: number;
}

export interface FixedRoutesProps {
  basePath: string;
  query: string;
  routes: FixedRouteSummary[];
  editing: FixedRouteDraft | null;
  elementOptions: SequenceItem[];
  guideOptions: PickerOption[];
  difficulties: string[];
  saveAction: FormAction;
  deleteAction: FormAction;
}

function guidesLabel(count: number): string {
  if (count === 0) {
    return "sin guías";
  }
  if (count === 1) {
    return "1 guía";
  }
  return count + " guías";
}

function sameKey(first: RouteKey, second: RouteKey): boolean {
  return first.state === second.state && first.municipality === second.municipality && first.name === second.name;
}

export function FixedRoutes(props: FixedRoutesProps) {
  const { basePath, editing } = props;

  function renderRoute(route: FixedRouteSummary) {
    let selected = false;
    if (editing !== null) {
      selected = sameKey(editing.key, route.key);
    }
    return (
      <li key={route.key.state + "|" + route.key.municipality + "|" + route.key.name}>
        <Link
          href={routeEditHref(basePath, route.key)}
          aria-current={selected}
          className={classNames(
            "block border-b border-line-2 px-4 py-3 hover:bg-side",
            selected && "bg-accent-soft shadow-[inset_3px_0_0_var(--color-accent)]",
          )}
        >
          <b className="block text-[13.5px] font-medium">{route.key.name}</b>
          <small className="text-xs text-muted">
            {route.key.municipality}, {route.key.state} · {route.steps} pasos · {guidesLabel(route.guides)}
          </small>
        </Link>
      </li>
    );
  }

  let editorKey = "nueva";
  if (editing !== null) {
    editorKey = routeEditHref(basePath, editing.key);
  }

  return (
    <>
      <PageHeader
        title="Rutas fijas"
        description="Recorridos prediseñados por expertos: su secuencia, sus datos y sus guías."
        action={
          <Link href={basePath} className={buttonClass("ghost")}>
            <Icon name="plus" size={16} />
            Registrar ruta fija
          </Link>
        }
      />
      <div className="mt-5 grid items-start gap-5 lg:grid-cols-[280px_minmax(0,1fr)]">
        <div className="overflow-hidden rounded-[14px] border border-line bg-surface">
          <form method="get" action={basePath} role="search" className="relative border-b border-line-2 p-3">
            <span className="pointer-events-none absolute left-6 top-1/2 -translate-y-1/2 text-faint">
              <Icon name="search" size={15} />
            </span>
            <input
              type="search"
              name="q"
              defaultValue={props.query}
              maxLength={100}
              placeholder="Buscar ruta"
              aria-label="Buscar ruta"
              className="h-9 w-full rounded-[9px] border border-line bg-paper pl-9 pr-3 text-[13.5px] outline-none focus:border-accent"
            />
          </form>
          {props.routes.length === 0 && <p className="px-4 py-6 text-center text-[13px] text-muted">Ninguna ruta fija coincide con la búsqueda.</p>}
          {props.routes.length > 0 && <ul className="-mb-px">{props.routes.map(renderRoute)}</ul>}
        </div>
        <FixedRouteEditor
          key={editorKey}
          action={props.saveAction}
          deleteAction={props.deleteAction}
          route={editing}
          elementOptions={props.elementOptions}
          guideOptions={props.guideOptions}
          difficulties={props.difficulties}
          cancelHref={basePath}
        />
      </div>
    </>
  );
}
