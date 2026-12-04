"use client";
/**
 * @file territory-form.tsx
 * @author Javier Otero
 * @brief Formulario de administración del catálogo territorial.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */
import { useActionState } from "react";
import { FieldError, FormResult } from "@/components/forms/form-feedback";
import { buttonClass } from "@/components/ui/button";
import { INITIAL_FORM_STATE, fieldError, submittedOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";

export interface ParentOption { value: string; label: string; }
interface Props {
  action: FormAction;
  depth: number;
  name: string;
  oldKey: string;
  parent: string;
  options: ParentOption[];
}
const INPUT = "h-9 w-full rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent";
const LABEL = "grid gap-1.5 text-[13px] font-medium text-ink-2";

/**
 * Renderiza los campos de alta y edición de la división territorial.
 * @param props - Datos y acciones proporcionados por el componente contenedor.
 */
export function TerritoryForm(props: Props) {
  const [state, action, pending] = useActionState(props.action, INITIAL_FORM_STATE);
  const error = fieldError(state, "nombre");
  function option(item: ParentOption) {
    return <option key={item.value} value={item.value}>{item.label}</option>;
  }
  return (
    <form action={action} className="flex h-full flex-col">
      <input type="hidden" name="depth" value={props.depth} />
      <input type="hidden" name="previous" value={props.oldKey} />
      <div className="grid gap-4 px-6 py-5">
        {props.depth > 1 && (
          <label className={LABEL}>
            División territorial superior
            <select name="parent" required defaultValue={submittedOr(state, "parent", props.parent)} className={INPUT}>
              <option value="">Selecciona una división</option>
              {props.options.map(option)}
            </select>
          </label>
        )}
        <label className={LABEL}>
          Nombre <span className="text-crit">*</span>
          <input name="nombre" maxLength={100} required defaultValue={submittedOr(state, "nombre", props.name)} aria-invalid={error !== ""} aria-describedby="territory-name-error" className={INPUT} />
          <FieldError id="territory-name-error" message={error} />
        </label>
        <FormResult state={state} />
      </div>
      <div className="mt-auto flex justify-end border-t border-line px-6 py-4">
        <button type="submit" disabled={pending} className={buttonClass("primary")}>Guardar</button>
      </div>
    </form>
  );
}
