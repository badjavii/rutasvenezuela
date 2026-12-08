import Link from "next/link";
import { classNames } from "@/lib/class-names";

// Interruptor de estados de una muestra (/muestra): enlaces a la misma página con otros
// datos de ejemplo. Solo desarrollo.

export interface PreviewState {
  label: string;
  href: string;
  active: boolean;
}

export function StateSwitch({ states }: { states: PreviewState[] }) {
  function renderState(state: PreviewState) {
    return (
      <Link key={state.label} href={state.href} className={classNames("whitespace-nowrap rounded-[7px] px-2.5 py-1 font-medium", state.active && "bg-surface text-ink shadow-sm")}>
        {state.label}
      </Link>
    );
  }
  return (
    <div className="mb-5 flex flex-wrap items-center gap-2 text-[12.5px] text-muted">
      <span>Muestra · estado</span>
      <div className="flex flex-wrap gap-1 rounded-[9px] bg-track p-1">{states.map(renderState)}</div>
    </div>
  );
}
