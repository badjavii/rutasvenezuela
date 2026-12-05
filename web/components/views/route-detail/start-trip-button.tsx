"use client";

import { useActionState } from "react";
import { buttonClass } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";
import type { RouteKey } from "@/lib/route-links";

// Iniciar recorrido (HU-21, criterios 1 y 2). La acción crea el recorrido con el
// visitante de la sesión y la hora del gestor, y lleva a Mis recorridos. Si la ruta es
// una dinámica privada de otro visitante, el gestor lo rechaza (RR-112) y el mensaje
// aparece aquí.

export function StartTripButton({ action, route }: { action: FormAction; route: RouteKey }) {
  const [state, formAction, pending] = useActionState(action, INITIAL_FORM_STATE);
  return (
    <form action={formAction} className="grid justify-items-end gap-2">
      <input type="hidden" name="ruta_estado" value={route.state} />
      <input type="hidden" name="ruta_municipio" value={route.municipality} />
      <input type="hidden" name="ruta_nombre" value={route.name} />
      <button type="submit" disabled={pending} className={buttonClass("primary")}>
        <Icon name="walk" size={16} />
        Iniciar recorrido
      </button>
      {state.status === "ok" && (
        <p role="status" className="max-w-sm rounded-[10px] border border-line bg-surface px-3 py-2 text-[13px] text-ink">
          {state.message}
        </p>
      )}
      {state.status === "error" && (
        <p role="alert" className="max-w-sm rounded-[10px] border border-crit-line bg-crit-soft px-3 py-2 text-[13px] text-crit">
          {state.message}
        </p>
      )}
    </form>
  );
}
