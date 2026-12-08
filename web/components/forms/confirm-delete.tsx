"use client";
/**
 * @file confirm-delete.tsx
 * @brief Diálogo de confirmación y resultado de eliminación.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */

import { useActionState, useRef } from "react";
import { buttonClass } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";

// Eliminar un registro: pide confirmación en un diálogo y, si el gestor lo rechaza
// (por ejemplo, una ruta con recorridos), muestra su motivo en el mismo diálogo.

export interface ConfirmDeleteProps {
  itemLabel: string;
  description: string;
  action: FormAction;
  fields: Record<string, string>;
  triggerLabel?: string;
}

/**
 * Solicita confirmación y muestra el resultado de la acción de eliminación.
 */
export function ConfirmDelete({ itemLabel, description, action, fields, triggerLabel }: ConfirmDeleteProps) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [state, formAction, pending] = useActionState(action, INITIAL_FORM_STATE);

  function handleOpen(): void {
    if (dialog.current !== null) {
      dialog.current.showModal();
    }
  }

  function handleClose(): void {
    if (dialog.current !== null) {
      dialog.current.close();
    }
  }

  function renderField(name: string) {
    return <input key={name} type="hidden" name={name} value={fields[name]} />;
  }

  let body = (
    <form action={formAction}>
      {Object.keys(fields).map(renderField)}
      <h3 className="text-lg font-semibold tracking-tight">¿Eliminar «{itemLabel}»?</h3>
      <p className="mt-2 text-[13.5px] text-muted">{description}</p>
      <div className="mt-5 flex justify-end gap-2">
        <button type="button" onClick={handleClose} className={buttonClass("ghost")}>
          Cancelar
        </button>
        <button type="submit" disabled={pending} className={buttonClass("danger")}>
          Eliminar
        </button>
      </div>
    </form>
  );
  if (state.status === "error") {
    body = (
      <div role="alert">
        <span className="grid h-10 w-10 place-items-center rounded-full bg-crit-soft text-crit">
          <Icon name="alert" />
        </span>
        <h3 className="mt-3 text-lg font-semibold tracking-tight">No se puede eliminar «{itemLabel}»</h3>
        <p className="mt-2 text-[13.5px] text-muted">{state.message}</p>
        <div className="mt-5 flex justify-end">
          <button type="button" onClick={handleClose} className={buttonClass("primary")}>
            Entendido
          </button>
        </div>
      </div>
    );
  }
  if (state.status === "ok") {
    body = (
      <div role="status">
        <h3 className="text-lg font-semibold tracking-tight">Se eliminó «{itemLabel}»</h3>
        <p className="mt-2 text-[13.5px] text-muted">{state.message}</p>
        <div className="mt-5 flex justify-end">
          <button type="button" onClick={handleClose} className={buttonClass("primary")}>
            Cerrar
          </button>
        </div>
      </div>
    );
  }

  let trigger = (
    <button
      type="button"
      onClick={handleOpen}
      title="Eliminar"
      aria-label={"Eliminar " + itemLabel}
      className="grid h-8 w-8 place-items-center rounded-lg text-muted hover:bg-side hover:text-crit"
    >
      <Icon name="trash" size={16} />
    </button>
  );
  if (triggerLabel !== undefined) {
    trigger = (
      <button type="button" onClick={handleOpen} className={buttonClass("danger")}>
        {triggerLabel}
      </button>
    );
  }

  return (
    <>
      {trigger}
      <dialog ref={dialog} className="m-auto w-[min(440px,calc(100vw-32px))] rounded-[14px] border border-line bg-surface p-6 text-ink backdrop:bg-ink/30">
        {body}
      </dialog>
    </>
  );
}
