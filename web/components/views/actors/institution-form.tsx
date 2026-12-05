"use client";
/**
 * @file institution-form.tsx
 * @author Javier Otero
 * @brief Formulario de identificación, competencia y acceso de instituciones.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */
import { useActionState } from "react";
import { MultiPicker } from "@/components/forms/multi-picker";
import type { PickerOption } from "@/components/forms/multi-picker";
import { FieldError, FormResult } from "@/components/forms/form-feedback";
import { INITIAL_FORM_STATE, fieldError, submittedListOr, submittedOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";
import { buttonClass } from "@/components/ui/button";
import { encodeKeyParts } from "@/lib/key-parts";

export interface InstitutionViewRow {
  rif: string;
  name: string;
  level: string;
  liaison: string;
  decree: string;
  municipalities: string[][];
  blocked: string;
}
interface Props { live?: boolean; action: FormAction; institution: InstitutionViewRow | null; options: PickerOption[]; }
const INPUT = "h-9 w-full rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent";
const LABEL = "grid gap-1.5 text-[13px] font-medium text-ink-2";
const FIELDS = [
  { key: "rif", label: "RIF institucional", max: 30 },
  { key: "denominacion", label: "Denominación oficial", max: 100 },
  { key: "enlace", label: "Funcionario enlace", max: 100 },
  { key: "decreto", label: "Decreto de adscripción patrimonial", max: 100 },
];

/**
 * Renderiza identificación, competencias y credenciales de la institución.
 */
export function InstitutionForm({ action, institution, options, live }: Props) {
  const [state, formAction, pending] = useActionState(action, INITIAL_FORM_STATE);
  let original: Record<string, string> = {};
  let chosen: string[] = [];
  if (institution !== null) {
    original = { rif: institution.rif, denominacion: institution.name, enlace: institution.liaison, decreto: institution.decree, nivel: institution.level };
    chosen = institution.municipalities.map(encodeKeyParts);
  }
  const values = submittedListOr(state, "municipio", chosen);
  function selected(option: PickerOption): boolean { return values.includes(option.value); }
  function renderField(field: { key: string; label: string; max: number }) {
    const error = fieldError(state, field.key);
    return <label key={field.key} className={LABEL}>
      {field.label}
      <input name={field.key} required maxLength={field.max} defaultValue={submittedOr(state, field.key, original[field.key] || "")} aria-invalid={error !== ""} aria-describedby={field.key + "-error"} className={INPUT} />
      <FieldError id={field.key + "-error"} message={error} />
    </label>;
  }
  let previous = "";
  if (institution !== null) previous = institution.rif;
  return <form action={formAction} className="flex h-full flex-col">
    <input type="hidden" name="previous" value={previous} />
    <section className="grid gap-4 border-b border-line-2 px-6 py-5">
      <h4 className="text-[11px] font-semibold uppercase tracking-wider text-faint">Identificación</h4>
      {FIELDS.map(renderField)}
      <label className={LABEL}>Nivel territorial
        <select name="nivel" required defaultValue={submittedOr(state, "nivel", original.nivel || "")} className={INPUT}>
          <option value="">Selecciona un nivel</option>
          <option value="municipal">Municipal</option>
          <option value="estadal">Estadal</option>
          <option value="nacional">Nacional</option>
        </select>
        <FieldError id="nivel-error" message={fieldError(state, "nivel")} />
      </label>
    </section>
    <section className="grid gap-3 border-b border-line-2 px-6 py-5">
      <h4 className="text-[11px] font-semibold uppercase tracking-wider text-faint">Competencia territorial</h4>
      <MultiPicker name="municipio" label="Municipios" initial={options.filter(selected)} options={options} placeholder="Agregar municipio" emptyText="Sin municipios asignados." help="Municipal: un municipio. Estadal: municipios del mismo estado." field={{ required: true }} />
      <FieldError id="municipio-error" message={fieldError(state, "municipio")} />
    </section>
    <section className="grid gap-3 px-6 py-5">
      <h4 className="text-[11px] font-semibold uppercase tracking-wider text-faint">Acceso</h4>
      <label className={LABEL}>Contraseña
        <input name="contrasena" type="password" autoComplete="new-password" required={institution === null} className={INPUT} />
        <span className="text-xs font-normal text-muted">En edición, dejar vacía conserva la contraseña. {!live && "No introducir credenciales reales en la muestra."}</span>
        <FieldError id="contrasena-error" message={fieldError(state, "contrasena")} />
      </label>
      <FormResult state={state} />
    </section>
    <div className="mt-auto flex justify-end border-t border-line px-6 py-4"><button type="submit" disabled={pending} className={buttonClass("primary")}>Guardar institución</button></div>
  </form>;
}
