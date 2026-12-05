"use client";
/**
 * @file visitor-form.tsx
 * @author Valeria Loreto
 * @brief Formulario para registrar o editar el perfil de un visitante en V18.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
import { useActionState } from "react";
import { buttonClass } from "@/components/ui/button";
import { INITIAL_FORM_STATE, submittedOr, type FormAction } from "@/lib/form-state";
import { visitorFields, type Visitor } from "@/lib/visitors";

const inputClass = "h-10 w-full rounded-lg border border-line bg-surface px-3 text-sm focus:border-accent";
const bloodGroups = ["O+", "O-", "A+", "A-", "B+", "B-", "AB+", "AB-"];

export function VisitorForm({ visitor, action }: { visitor: Visitor | null; action: FormAction }) {
  const [state, formAction, pending] = useActionState(action, INITIAL_FORM_STATE);
  function option(value: string) { return <option key={value}>{value}</option>; }
  function renderField([key,label,limit]: typeof visitorFields[number]) {
    const value = submittedOr(state,key,visitor?.[key] ?? "");
    let input = <input name={key} defaultValue={value} maxLength={limit} required className={inputClass} />;
    if (key === "grupo_sanguineo") {
      input = <select key={value} name={key} defaultValue={value} required className={inputClass}>
        <option value="">Seleccionar</option>{bloodGroups.map(option)}
      </select>;
    }
    return <label key={key} className="grid gap-1 text-sm">{label}{input}
      {state.fieldErrors[key] && <span className="text-crit">{state.fieldErrors[key]}</span>}
    </label>;
  }
  let passwordLabel = "Contraseña";
  if (visitor) passwordLabel = "Nueva contraseña (opcional)";
  return <form action={formAction} className="grid gap-4 px-6 py-5">
    {visitorFields.map(renderField)}
    <label className="grid gap-1 text-sm">{passwordLabel}
      <input type="password" name="password" autoComplete="new-password" required={!visitor} className={inputClass} />
      {state.fieldErrors.password && <span className="text-crit">{state.fieldErrors.password}</span>}
    </label>
    {state.status === "error" && <p role="alert" className="text-sm text-crit">{state.message}</p>}
    <button type="submit" disabled={pending} className={buttonClass("primary")}>Guardar visitante</button>
  </form>;
}
