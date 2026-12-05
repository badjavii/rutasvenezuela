"use client";
/**
 * @file official-form.tsx
 * @author Valeria Loreto
 * @brief Formulario de alta y edición del funcionario y su adscripción.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
import { useActionState } from "react";
import { buttonClass } from "@/components/ui/button";
import { INITIAL_FORM_STATE, submittedOr, type FormAction } from "@/lib/form-state";
import { officialFields, type InstitutionOption, type Official } from "@/lib/officials";

const inputClass = "h-10 w-full rounded-lg border border-line bg-surface px-3 text-sm focus:border-accent";

export function OfficialForm({ official, institutions, action }: {
  official?: Official; institutions: InstitutionOption[]; action: FormAction;
}) {
  const [state, formAction, pending] = useActionState(action,INITIAL_FORM_STATE);
  function option(item: InstitutionOption) {
    return <option key={item.rif_institucional} value={item.rif_institucional}>{item.denominacion} · {item.rif_institucional}</option>;
  }
  function renderField([key,label,limit]: typeof officialFields[number]) {
    const value = submittedOr(state,key,official?.[key] ?? "");
    let input = <input name={key} defaultValue={value} maxLength={limit} required className={inputClass} />;
    if (key === "rif_institucional") {
      input = <select key={value} name={key} defaultValue={value} required className={inputClass}>
        <option value="">Seleccionar institución</option>{institutions.map(option)}
      </select>;
    }
    return <label key={key} className="grid gap-1 text-sm">{label}{input}
      {state.fieldErrors[key] && <span className="text-crit">{state.fieldErrors[key]}</span>}
    </label>;
  }
  let passwordLabel = "Contraseña";
  if (official) passwordLabel = "Nueva contraseña (opcional)";
  return <form action={formAction} className="grid gap-4 px-6 py-5">
    {officialFields.map(renderField)}
    <label className="grid gap-1 text-sm">{passwordLabel}
      <input type="password" name="password" autoComplete="new-password" required={!official} className={inputClass} />
      {state.fieldErrors.password && <span className="text-crit">{state.fieldErrors.password}</span>}
    </label>
    {state.status === "error" && <p role="alert" className="text-sm text-crit">{state.message}</p>}
    {!institutions.length && <p role="status">Primero debe registrarse una institución.</p>}
    <button type="submit" disabled={pending || !institutions.length} className={buttonClass("primary")}>Guardar funcionario</button>
  </form>;
}
