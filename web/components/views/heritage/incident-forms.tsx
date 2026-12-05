"use client";
/**
 * @file incident-forms.tsx
 * @author Javier Otero
 * @brief Formularios de reporte y gestión de incidencias.
 * @security Los datos ocultos no autorizan una operación; la acción real debe validar sesión.
 */
import { useActionState } from "react";
import { MultiPicker } from "@/components/forms/multi-picker";
import type { PickerOption } from "@/components/forms/multi-picker";
import { FieldError,FormResult } from "@/components/forms/form-feedback";
import { buttonClass } from "@/components/ui/button";
import { INITIAL_FORM_STATE,fieldError,submittedOr,submittedListOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";
const INPUT="h-9 w-full rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent";
const LABEL="grid gap-1.5 text-[13px] font-medium text-ink-2";
const TEXTAREA="rounded-[9px] border border-line bg-surface p-2.5 text-[13.5px]";
function option(item: PickerOption) { return <option key={item.value} value={item.value}>{item.label}</option>; }

/**
 * Renderiza HU-19 con objetivo hito o secuencia de tramos.
 * @param props - Opciones de catálogo y acción de aplicación.
 */
export function IncidentReportForm(props:{landmarks:PickerOption[];segments:PickerOption[];variant:string;action:FormAction}) {
  const [state,action,pending]=useActionState(props.action,INITIAL_FORM_STATE);
  const selected=submittedListOr(state,"segments",[]);
  function chosen(item:PickerOption):boolean { return selected.includes(item.value); }
  return <form action={action} className="grid gap-4 rounded-[12px] border border-line bg-surface p-5">
    <input type="hidden" name="variant" value={props.variant}/>
    {/* Identificar el objetivo; el gestor verifica RR-84 y RR-85. */}
    <section className="grid gap-3">
      <h2 className="text-sm font-semibold">Objetivo afectado</h2>
      <label className={LABEL}>Hito
        <select name="landmark" className={INPUT} defaultValue={submittedOr(state,"landmark","")}><option value="">Sin hito seleccionado</option>{props.landmarks.map(option)}</select>
        <FieldError id="landmark-error" message={fieldError(state,"landmark")}/>
      </label>
      <MultiPicker name="segments" label="Tramos afectados" initial={props.segments.filter(chosen)} options={props.segments} placeholder="Agregar tramo" emptyText="Sin tramos seleccionados." help="Elige un hito o una secuencia de tramos."/>
    </section>
    {/* Datos de detección y estimación, sin estado ni identificador manual. */}
    <section className="grid gap-3 border-t border-line pt-4">
      <h2 className="text-sm font-semibold">Descripción del reporte</h2>
      <div className="grid gap-3 sm:grid-cols-2">
        <label className={LABEL}>Fecha y hora de detección<input required name="detected" type="datetime-local" className={INPUT} defaultValue={submittedOr(state,"detected","2026-12-04T10:00")}/><FieldError id="detected-error" message={fieldError(state,"detected")}/></label>
        <label className={LABEL}>Resolución estimada<input required name="estimated" type="date" className={INPUT} defaultValue={submittedOr(state,"estimated","2026-12-08")}/><FieldError id="estimated-error" message={fieldError(state,"estimated")}/></label>
      </div>
      <label className={LABEL}>Severidad<select required name="severity" className={INPUT} defaultValue={submittedOr(state,"severity","medio")}><option value="bajo">Bajo</option><option value="medio">Medio</option><option value="crítico">Crítico</option></select><FieldError id="severity-error" message={fieldError(state,"severity")}/></label>
      <label className={LABEL}>Narrativa<textarea required name="narrative" rows={4} className={TEXTAREA} defaultValue={submittedOr(state,"narrative","")}/><FieldError id="narrative-error" message={fieldError(state,"narrative")}/></label>
    </section>
    <FormResult state={state}/>
    <div className="flex justify-end"><button disabled={pending} type="submit" className={buttonClass("primary")}>Enviar reporte</button></div>
  </form>;
}

/**
 * Representa el formulario de la acción elegida sobre una incidencia.
 * @param props - Número de reporte, plazo, acción y handler del servidor.
 */
export function IncidentManagementForm(props:{id:number;limit:string;operation:string;action:FormAction}) {
  const [state,action,pending]=useActionState(props.action,INITIAL_FORM_STATE);
  return <form action={action} className="grid gap-4 px-6 py-5">
    <input type="hidden" name="id" value={props.id}/>
    <input type="hidden" name="operation" value={props.operation}/>
    {props.operation==="verificar" && <>
      <label className={LABEL}>Decisión<select name="decision" className={INPUT}><option value="confirmar">Confirmar</option><option value="descartar">Descartar</option></select></label>
      <label className={LABEL}>Severidad<select name="severity" className={INPUT}><option value="bajo">Bajo</option><option value="medio">Medio</option><option value="crítico">Crítico</option></select></label>
    </>}
    {props.operation==="prorrogar" && <>
      <p className="text-sm text-muted">Plazo vigente: {props.limit}</p>
      <label className={LABEL}>Nueva fecha<input name="date" type="date" required className={INPUT} defaultValue={submittedOr(state,"date",props.limit)}/><FieldError id="date-error" message={fieldError(state,"date")}/></label>
      <label className={LABEL}>Justificación<textarea name="reason" rows={4} className={TEXTAREA} defaultValue={submittedOr(state,"reason","")}/></label>
    </>}
    {props.operation==="cerrar" && <p className="text-sm text-muted">El gestor verificará competencia y estado activo antes de registrar el cierre.</p>}
    <FormResult state={state}/>
    <div className="flex justify-end"><button disabled={pending} type="submit" className={buttonClass("primary")}>Confirmar operación</button></div>
  </form>;
}
