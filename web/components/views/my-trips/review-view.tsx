"use client";
/**
 * @file review-view.tsx
 * @author Javier Otero
 * @brief V06/HU-22: selector de recorrido, objetivos y formulario de evaluación.
 * @security Los datos de elegibilidad son resultados de lectura; la acción real
 * debe revalidar identidad, pertenencia y reglas en PostgreSQL.
 */
import { useActionState, useState } from "react";
import { Badge } from "@/components/ui/badge";
import { Callout } from "@/components/ui/callout";
import { EmptyState } from "@/components/ui/empty-state";
import { buttonClass } from "@/components/ui/button";
import { FieldError,FormResult } from "@/components/forms/form-feedback";
import { INITIAL_FORM_STATE,fieldError,submittedOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";
import { encodeKeyParts } from "@/lib/key-parts";
import type { ReviewTrip,ReviewTarget } from "@/lib/review-targets";

const INPUT = "h-9 w-full rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent";
const STARS = [1,2,3,4,5];

function tripStatus(trip: ReviewTrip): string {
  if (trip.status === null) return "en curso";
  return trip.status;
}

/**
 * Presenta una escala de 1 a 5 estrellas con controles de teclado nativos.
 * @param props - Etiqueta, nombre de campo y valor recuperado tras un error.
 */
function Stars(props:{name:string;label:string;value:string;error:string}) {
  function option(value:number) {
    return <label key={value} className="cursor-pointer">
      <input type="radio" name={props.name} value={value} defaultChecked={props.value===String(value)} required className="peer sr-only"/>
      <span className="inline-flex items-center gap-1 rounded-lg border border-line px-2.5 py-2 text-sm peer-checked:border-accent peer-checked:bg-accent-soft peer-checked:text-accent-2 peer-focus-visible:ring-2 peer-focus-visible:ring-accent"><span aria-hidden="true">★</span>{value}<span className="sr-only"> estrellas</span></span>
    </label>;
  }
  return <fieldset className="grid gap-2"><legend className="text-sm font-medium">{props.label}</legend><div className="flex flex-wrap gap-1.5">{STARS.map(option)}</div><FieldError id={props.name+"-error"} message={props.error}/></fieldset>;
}

/** @brief Formulario de un objetivo; código, fecha y marca los genera el gestor. */
function ReviewForm(props:{trip:ReviewTrip;kind:"ruta"|"hito";target:ReviewTarget;action:FormAction}) {
  const [state,action,pending]=useActionState(props.action,INITIAL_FORM_STATE);
  return <form action={action} className="grid gap-5 rounded-[12px] border border-line bg-surface p-5">
    <input type="hidden" name="trip" value={props.trip.id}/>
    <input type="hidden" name="kind" value={props.kind}/>
    <input type="hidden" name="target" value={encodeKeyParts(props.target.key)}/>
    <div><h3 className="text-base font-semibold">{props.target.name}</h3><p className="mt-1 text-xs text-muted">Recorrido #{props.trip.id} · {props.trip.finishedAt}</p></div>
    {props.trip.status==="completado" && <Callout tone="ok">El gestor marcará la reseña como recorrido verificado.</Callout>}
    {props.trip.status==="abandonado" && <Callout tone="info">Se puede evaluar el hito visitado. La reseña no tendrá la marca de recorrido verificado.</Callout>}
    <Stars name="experience" label="Calificación de la experiencia" value={submittedOr(state,"experience","")} error={fieldError(state,"experience")}/>
    <Stars name="safety" label="Seguridad percibida" value={submittedOr(state,"safety","")} error={fieldError(state,"safety")}/>
    <label className="grid gap-1.5 text-sm font-medium">Opinión<textarea name="opinion" rows={4} className="rounded-[9px] border border-line bg-surface p-2.5 text-[13.5px]" defaultValue={submittedOr(state,"opinion","")} /><FieldError id="opinion-error" message={fieldError(state,"opinion")}/></label>
    <FormResult state={state}/>
    <div className="flex justify-end"><button type="submit" disabled={pending || state.status==="ok"} className={buttonClass("primary")}>Publicar evaluación</button></div>
  </form>;
}

/**
 * Selecciona un recorrido y un objetivo retornados por la capa de aplicación.
 * @param props - Recorridos, selección inicial y acción proporcionada por el servidor.
 * @note Las opciones no conceden permisos y pueden quedar desactualizadas.
 */
export function ReviewView(props:{trips:ReviewTrip[];initialId:number;initialKind:"ruta"|"hito";action:FormAction}) {
  const [id,setId]=useState(props.initialId);
  const [kind,setKind]=useState<"ruta"|"hito">(props.initialKind);
  const [targetKey,setTargetKey]=useState("");
  let trip:ReviewTrip|undefined;
  for (const item of props.trips) if (item.id===id) trip=item;
  function changeTrip(event:React.ChangeEvent<HTMLSelectElement>):void {
    setId(Number(event.target.value));setTargetKey("");
  }
  function chooseRoute():void {setKind("ruta");setTargetKey("");}
  function chooseLandmark():void {setKind("hito");setTargetKey("");}
  function changeTarget(event:React.ChangeEvent<HTMLSelectElement>):void {setTargetKey(event.target.value);}
  function tripOption(item:ReviewTrip) {return <option key={item.id} value={item.id}>#{item.id} · {item.route.name} · {tripStatus(item)}</option>;}
  function targetOption(item:ReviewTarget) {
    let suffix="";
    if (item.previousCode!==null) suffix=" · ya evaluado";
    else if (!item.eligible) suffix=" · no disponible";
    return <option key={encodeKeyParts(item.key)} value={encodeKeyParts(item.key)}>{item.name}{suffix}</option>;
  }
  if (props.trips.length===0) return <EmptyState title="Sin recorridos disponibles">Completa un recorrido o visita un hito para poder evaluarlo.</EmptyState>;
  if (trip===undefined) return <EmptyState title="Selecciona un recorrido"/>;
  let target:ReviewTarget|undefined=trip.route;
  if (kind==="hito") {
    target=trip.landmarks[0];
    for (const item of trip.landmarks) if (encodeKeyParts(item.key)===targetKey) target=item;
  }
  let tone:"ok"|"warn"|"neutral"="neutral";
  if (trip.status==="completado") tone="ok";
  if (trip.status==="abandonado") tone="warn";
  let blocked="El recorrido todavía no terminó.";
  if (trip.status==="abandonado" && kind==="ruta") blocked="Para evaluar una ruta, el recorrido debe estar completado. Puedes evaluar los hitos que visitaste.";
  if (target && target.previousCode!==null) blocked="Este objetivo ya fue evaluado en este recorrido (RR-100). Las reseñas anteriores se conservan.";
  let key="";
  if (target) key=encodeKeyParts(target.key);
  return <div className="grid max-w-3xl gap-4">
    <section className="grid gap-4 rounded-[12px] border border-line bg-surface p-5">
      <label className="grid gap-1.5 text-sm font-medium">Recorrido<select className={INPUT} value={id} onChange={changeTrip}>{props.trips.map(tripOption)}</select></label>
      <div className="flex flex-wrap items-center gap-2"><Badge tone={tone}>{tripStatus(trip)}</Badge><span className="text-xs text-muted">Inicio: {trip.startedAt}</span>{trip.finishedAt && <span className="text-xs text-muted">Fin: {trip.finishedAt}</span>}</div>
      <div className="flex flex-wrap gap-2" aria-label="Tipo de objetivo">
        <button type="button" aria-pressed={kind==="ruta"} className={buttonClass("ghost")+" border border-line"} onClick={chooseRoute}>Evaluar ruta</button>
        <button type="button" aria-pressed={kind==="hito"} className={buttonClass("ghost")+" border border-line"} onClick={chooseLandmark}>Evaluar hito</button>
      </div>
      {kind==="hito" && trip.landmarks.length>0 && <label className="grid gap-1.5 text-sm font-medium">Hito transitado<select className={INPUT} value={key} onChange={changeTarget}>{trip.landmarks.map(targetOption)}</select></label>}
    </section>
    {target===undefined && <Callout tone="info">No hay hitos transitados disponibles para este recorrido.</Callout>}
    {target && !target.eligible && <div className="grid gap-2"><Callout tone="warn">{blocked}</Callout>{target.previousCode && <p className="text-xs text-muted">Código anterior: {target.previousCode}</p>}</div>}
    {target && target.eligible && <ReviewForm key={String(id)+kind+key} trip={trip} kind={kind} target={target} action={props.action}/>}
  </div>;
}
