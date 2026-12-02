"use client";

import { useActionState } from "react";
import { buttonClass } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";

// Agregar un tramo a la vía elegida (HU-35.1). El número lo asigna la rutina.
export function AddSegment({ action, road }: { action: FormAction; road: string }) {
  const [state, formAction, pending] = useActionState(action, INITIAL_FORM_STATE);
  return (
    <form action={formAction} className="grid justify-items-end gap-1">
      <input type="hidden" name="via" value={road} />
      <button type="submit" disabled={pending} className={buttonClass("primary")}>
        <Icon name="plus" size={16} />
        Agregar tramo
      </button>
      {state.message !== "" && (
        <span role="status" className="text-[12.5px] text-muted">
          {state.message}
        </span>
      )}
    </form>
  );
}
