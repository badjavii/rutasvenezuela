/**
 * @file merchant-form.tsx
 * @author Valeria Loreto
 * @brief Edición de los datos y el horario de atención de un comercio.
 */
"use client";

import { useActionState } from "react";
import { buttonClass } from "@/components/ui/button";
import { WeeklySchedule } from "@/components/schedule/weekly-schedule";
import { INITIAL_FORM_STATE, submittedOr, type FormAction } from "@/lib/form-state";
import { categories, displayTime, merchantFields, type Merchant } from "@/lib/merchants";
import { groupSchedule, type ScheduleEntry } from "@/lib/schedule";

const inputClass = "h-10 w-full rounded-lg border border-line bg-surface px-3 text-sm focus:border-accent";
const numeric: Record<string,{ min?: number; max?: number; step: string }> = {
  aforo: { min: 1, max: 2147483647, step: "1" },
  latitud: { min: -90, max: 90, step: "0.000001" }, longitud: { min: -180, max: 180, step: "0.000001" },
  elevacion: { min: -99999999.99, max: 99999999.99, step: "0.01" },
};

export function MerchantForm({ merchant, action }: { merchant?: Merchant; action: FormAction }) {
  const [state, formAction, pending] = useActionState(action,INITIAL_FORM_STATE);
  function option(value: string) { return <option key={value}>{value}</option>; }
  function field([key,label,limit]: typeof merchantFields[number]) {
    const value = submittedOr(state,key,String(merchant?.[key] ?? ""));
    let control = <input name={key} defaultValue={value} maxLength={limit} required className={inputClass} />;
    if (numeric[key]) control = <input type="number" name={key} defaultValue={value} required {...numeric[key]} className={inputClass} />;
    if (key === "categoria_comercial") control = <select key={value} name={key} defaultValue={value} required className={inputClass}>
      <option value="">Seleccionar categoría</option>{categories.map(option)}</select>;
    return <label key={key} className="grid gap-1 text-sm">{label}{control}
      {state.fieldErrors[key] && <span className="text-crit">{state.fieldErrors[key]}</span>}</label>;
  }
  const entries: ScheduleEntry[] = [];
  let exactTimes = false;
  for (const item of merchant?.horarios ?? []) {
    const opens = displayTime(item.opens);
    const closes = displayTime(item.closes);
    if (opens.length>5 || closes.length>5 || closes==="24:00") exactTimes = true;
    entries.push({ day: item.day, opens, closes });
  }
  const rows = groupSchedule(entries);
  if (!rows.length) rows.push({ days: [], opens: "08:00", closes: "17:00" });
  let passwordLabel = "Contraseña";
  if (merchant) passwordLabel = "Nueva contraseña (opcional)";
  return <form action={formAction} className="grid gap-4 px-6 py-5">
    {merchantFields.map(field)}
    <WeeklySchedule name="horarios" label="Horario de atención" initialRows={rows} preserveExactTimes={exactTimes} />
    {state.fieldErrors.horarios && <p className="text-sm text-crit">{state.fieldErrors.horarios}</p>}
    <label className="grid gap-1 text-sm">{passwordLabel}
      <input type="password" name="password" autoComplete="new-password" required={!merchant} className={inputClass} />
      {state.fieldErrors.password && <span className="text-crit">{state.fieldErrors.password}</span>}
    </label>
    {state.status === "error" && <p role="alert" className="text-sm text-crit">{state.message}</p>}
    <button type="submit" disabled={pending} className={buttonClass("primary")}>Guardar comercio</button>
  </form>;
}
