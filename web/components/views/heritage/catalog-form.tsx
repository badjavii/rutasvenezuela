"use client";
/**
 * @file catalog-form.tsx
 * @author Javier Otero
 * @brief Formulario de catálogo patrimonial y realidad aumentada.
 * @note El formulario no autoriza ni escribe por sí mismo; recibe una acción.
 */
import { useActionState } from "react";
import { MultiPicker } from "@/components/forms/multi-picker";
import type { PickerOption } from "@/components/forms/multi-picker";
import { FieldError, FormResult } from "@/components/forms/form-feedback";
import { buttonClass } from "@/components/ui/button";
import { INITIAL_FORM_STATE, fieldError, submittedOr, submittedListOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";

export type CatalogFieldKind = "text" | "number" | "date" | "time" | "textarea" | "select" | "multiple";
export interface CatalogField {
  name: string;
  label: string;
  kind: CatalogFieldKind;
  required?: boolean;
  options?: PickerOption[];
  help?: string;
}
interface Props {
  tab: string;
  previous: string;
  values: Record<string,string>;
  fields: CatalogField[];
  action: FormAction;
}
const INPUT = "h-9 w-full rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent";
const LABEL = "grid gap-1.5 text-[13px] font-medium text-ink-2";

/** @brief Lee listas JSON de los registros reales; conserva compatibilidad con muestras antiguas. */
function storedOptions(value:string):string[] {
  try {
    const parsed:unknown=JSON.parse(value);
    if(Array.isArray(parsed)) {
      const items:string[]=[];
      for(const item of parsed) if(typeof item==="string")items.push(item);
      return items;
    }
  } catch { /* Las muestras anteriores usan el separador vertical. */ }
  return value.split("|").filter(Boolean);
}

function option(item: PickerOption) {
  return <option key={item.value} value={item.value}>{item.label}</option>;
}

/**
 * Presenta los campos del catálogo elegido en un panel lateral.
 * @param props - Campos, valores previos y acción de aplicación.
 * @returns Formulario con errores por campo y estado de envío.
 */
export function CatalogForm(props: Props) {
  const [state, action, pending] = useActionState(props.action, INITIAL_FORM_STATE);
  function renderField(field: CatalogField) {
    const error = fieldError(state,field.name);
    const stored = props.values[field.name] || "";
    const value = submittedOr(state,field.name,stored);
    const options = field.options || [];
    if (field.kind === "multiple") {
      const selected = submittedListOr(state,field.name,storedOptions(stored));
      function chosen(item: PickerOption): boolean { return selected.includes(item.value); }
      return <div key={field.name}>
        <MultiPicker name={field.name} label={field.label} initial={options.filter(chosen)} options={options} placeholder={"Agregar "+field.label.toLowerCase()} emptyText="Sin registros asociados." field={{required:field.required === true}} />
        <FieldError id={field.name+"-error"} message={error} />
      </div>;
    }
    let input = <input name={field.name} type={field.kind} step="any" defaultValue={value} required={field.required} className={INPUT} aria-invalid={error !== ""} />;
    if (field.kind === "textarea") {
      input = <textarea name={field.name} defaultValue={value} required={field.required} rows={3} className="rounded-[9px] border border-line bg-surface p-2.5 text-[13.5px]" aria-invalid={error !== ""} />;
    }
    if (field.kind === "select") {
      input = <select name={field.name} defaultValue={value} required={field.required} className={INPUT} aria-invalid={error !== ""}>
        <option value="">Selecciona una opción</option>{options.map(option)}
      </select>;
    }
    return <label key={field.name} className={LABEL}>
      <span>{field.label}{field.required && <span className="text-crit"> *</span>}</span>
      {input}
      {field.help && <span className="text-xs font-normal text-muted">{field.help}</span>}
      <FieldError id={field.name+"-error"} message={error} />
    </label>;
  }
  return <form action={action} className="flex h-full flex-col">
    {/* Identificar el registro sin concatenar sus claves naturales. */}
    <input type="hidden" name="tab" value={props.tab} />
    <input type="hidden" name="previous" value={props.previous} />
    <div className="grid gap-4 px-6 py-5">{props.fields.map(renderField)}<FormResult state={state} /></div>
    <div className="mt-auto flex justify-end border-t border-line px-6 py-4">
      <button type="submit" disabled={pending} className={buttonClass("primary")}>Guardar</button>
    </div>
  </form>;
}
