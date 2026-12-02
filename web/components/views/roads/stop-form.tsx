"use client";

import { useActionState, useState } from "react";
import type { ChangeEvent, ReactNode } from "react";
import { FieldError, FormResult } from "@/components/forms/form-feedback";
import { MultiPicker } from "@/components/forms/multi-picker";
import type { PickerOption } from "@/components/forms/multi-picker";
import { WeeklySchedule } from "@/components/schedule/weekly-schedule";
import { buttonClass } from "@/components/ui/button";
import { STOP_EQUIPMENT, STOP_MODALITIES, STOP_STATUSES, sentenceCase } from "@/lib/catalog-values";
import { classNames } from "@/lib/class-names";
import { INITIAL_FORM_STATE, fieldError, submittedListOr, submittedOr } from "@/lib/form-state";
import type { FormAction, FormState } from "@/lib/form-state";
import type { ScheduleRow } from "@/lib/schedule";
import { encodeSegmentKey } from "@/lib/segment-key";
import type { RoadKey } from "@/lib/segment-key";

// Formulario de una parada de transporte (HU-16.1 y HU-16.3): identificación,
// operación (tarifa, frecuencia, aforo, adecuación, horario y equipamiento), ubicación
// (tramo de una vía y coordenadas) e hitos cercanos. Las reglas (código único, vía
// habilitada, franjas sin solaparse) las aplica el gestor.

export interface RoadSegments {
  road: RoadKey;
  segments: number[];
}

export interface StopDraft {
  code: string;
  name: string;
  modality: string;
  status: string;
  fare: string;
  frequency: string;
  capacity: string;
  adequacy: string;
  schedule: ScheduleRow[];
  equipment: string[];
  road: RoadKey;
  segment: number;
  latitude: string;
  longitude: string;
  elevation: string;
  nearby: PickerOption[];
}

export interface StopFormProps {
  action: FormAction;
  stop: StopDraft | null;
  roads: RoadSegments[];
  adequacyLevels: string[];
  landmarkOptions: PickerOption[];
}

const INPUT = "h-9 w-full rounded-[9px] border bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent";
const LABEL = "grid gap-1.5 text-[13px] font-medium text-ink-2";

function inputClass(error: string): string {
  return classNames(INPUT, error !== "" && "border-crit", error === "" && "border-line");
}

function roadValue(road: RoadKey): string {
  return road.state + "|" + road.municipality + "|" + road.name;
}

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <fieldset className="grid gap-3 border-b border-line-2 px-6 py-5">
      <legend className="sr-only">{title}</legend>
      <h4 aria-hidden="true" className="text-[11px] font-semibold uppercase tracking-wider text-faint">
        {title}
      </h4>
      {children}
    </fieldset>
  );
}

function TextField(props: { state: FormState; name: string; label: string; stored: string; numeric?: boolean; maxLength?: number }) {
  const error = fieldError(props.state, props.name);
  let mode: "decimal" | undefined = undefined;
  let extra = "";
  if (props.numeric) {
    mode = "decimal";
    extra = " num";
  }
  return (
    <label className={LABEL}>
      <span>
        {props.label}
        <span className="text-crit"> *</span>
      </span>
      <input
        name={props.name}
        required
        inputMode={mode}
        maxLength={props.maxLength}
        defaultValue={submittedOr(props.state, props.name, props.stored)}
        aria-invalid={error !== ""}
        aria-describedby={props.name + "-error"}
        className={inputClass(error) + extra}
      />
      <FieldError id={props.name + "-error"} message={error} />
    </label>
  );
}

function SegmentSelects({ roads, road, segment, error }: { roads: RoadSegments[]; road: string; segment: number; error: string }) {
  const [chosenRoad, setChosenRoad] = useState<string>(road);
  let initialSegment = "";
  if (segment > 0) {
    initialSegment = String(segment);
  }
  const [chosenSegment, setChosenSegment] = useState<string>(initialSegment);

  function handleRoad(event: ChangeEvent<HTMLSelectElement>): void {
    setChosenRoad(event.target.value);
    setChosenSegment("");
  }

  function handleSegment(event: ChangeEvent<HTMLSelectElement>): void {
    setChosenSegment(event.target.value);
  }

  let current: RoadSegments | null = null;
  for (const option of roads) {
    if (roadValue(option.road) === chosenRoad) {
      current = option;
    }
  }

  function renderRoad(option: RoadSegments) {
    return (
      <option key={roadValue(option.road)} value={roadValue(option.road)}>
        {option.road.name} · {option.road.municipality}
      </option>
    );
  }

  function renderSegment(number: number) {
    return (
      <option key={number} value={String(number)}>
        Tramo {number}
      </option>
    );
  }

  let segmentKey = "";
  if (current !== null && chosenSegment !== "") {
    segmentKey = encodeSegmentKey({ road: current.road, number: Number(chosenSegment) });
  }
  let segments: number[] = [];
  if (current !== null) {
    segments = current.segments;
  }

  return (
    <>
      <div className="grid gap-3 sm:grid-cols-2">
        <label className={LABEL}>
          <span>
            Vía<span className="text-crit"> *</span>
          </span>
          <select value={chosenRoad} onChange={handleRoad} required aria-invalid={error !== ""} className={inputClass(error)}>
            <option value="">Elige una vía</option>
            {roads.map(renderRoad)}
          </select>
        </label>
        <label className={LABEL}>
          <span>
            Tramo<span className="text-crit"> *</span>
          </span>
          <select value={chosenSegment} onChange={handleSegment} required className={inputClass("")}>
            <option value="">Elige un tramo</option>
            {segments.map(renderSegment)}
          </select>
        </label>
      </div>
      <input type="hidden" name="tramo" value={segmentKey} />
      <FieldError id="tramo-error" message={error} />
    </>
  );
}

export function StopForm({ action, stop, roads, adequacyLevels, landmarkOptions }: StopFormProps) {
  const [state, formAction, pending] = useActionState(action, INITIAL_FORM_STATE);

  let draft: StopDraft = {
    code: "",
    name: "",
    modality: "",
    status: "activa",
    fare: "",
    frequency: "",
    capacity: "",
    adequacy: "",
    schedule: [],
    equipment: [],
    road: { state: "", municipality: "", name: "" },
    segment: 0,
    latitude: "",
    longitude: "",
    elevation: "",
    nearby: [],
  };
  if (stop !== null) {
    draft = stop;
  }

  function renderOption(value: string) {
    return (
      <option key={value} value={value}>
        {sentenceCase(value)}
      </option>
    );
  }

  function renderEquipment(value: string) {
    return (
      <label key={value} className="flex items-center gap-2 text-[13.5px]">
        <input
          type="checkbox"
          name="equipamiento"
          value={value}
          defaultChecked={submittedListOr(state, "equipamiento", draft.equipment).includes(value)}
          className="h-4 w-4 accent-accent"
        />
        {sentenceCase(value)}
      </label>
    );
  }

  function select(name: string, label: string, stored: string, options: string[]) {
    return (
      <label className={LABEL}>
        <span>
          {label}
          <span className="text-crit"> *</span>
        </span>
        <select name={name} required defaultValue={submittedOr(state, name, stored)} className={inputClass(fieldError(state, name))}>
          <option value="">Elige una opción</option>
          {options.map(renderOption)}
        </select>
        <FieldError id={name + "-error"} message={fieldError(state, name)} />
      </label>
    );
  }

  return (
    <form action={formAction} className="flex h-full flex-col">
      {stop !== null && <input type="hidden" name="parada_codigo" value={stop.code} />}
      <Section title="Identificación">
        <div className="grid gap-3 sm:grid-cols-2">
          <TextField state={state} name="codigo" label="Código oficial de terminal" stored={draft.code} maxLength={30} />
          <TextField state={state} name="nombre" label="Nombre" stored={draft.name} maxLength={100} />
          {select("modalidad", "Modalidad", draft.modality, STOP_MODALITIES)}
          {select("estado_parada", "Estado", draft.status, STOP_STATUSES)}
        </div>
      </Section>
      <Section title="Operación">
        <div className="grid gap-3 sm:grid-cols-2">
          <TextField state={state} name="tarifa" label="Tarifa básica (Bs.)" stored={draft.fare} numeric />
          <TextField state={state} name="frecuencia" label="Frecuencia de paso (min)" stored={draft.frequency} numeric />
          <TextField state={state} name="aforo" label="Aforo máximo" stored={draft.capacity} numeric />
          {select("adecuacion", "Adecuación para discapacidad", draft.adequacy, adequacyLevels)}
        </div>
        <WeeklySchedule
          name="horario"
          label="Horario de funcionamiento"
          initialRows={draft.schedule}
          help="Cada día marcado se guarda como una fila de funciona (RR-33); las franjas de un mismo día no pueden solaparse."
        />
        <FieldError id="horario-error" message={fieldError(state, "horario")} />
        <fieldset className="grid gap-2">
          <legend className="mb-1.5 text-[13px] font-medium text-ink-2">Equipamiento urbano</legend>
          <div className="grid gap-2 sm:grid-cols-2">{STOP_EQUIPMENT.map(renderEquipment)}</div>
        </fieldset>
      </Section>
      <Section title="Ubicación">
        <SegmentSelects
          roads={roads}
          road={roadValue(draft.road)}
          segment={draft.segment}
          error={fieldError(state, "tramo")}
        />
        <div className="grid gap-3 sm:grid-cols-3">
          <TextField state={state} name="latitud" label="Latitud" stored={draft.latitude} numeric />
          <TextField state={state} name="longitud" label="Longitud" stored={draft.longitude} numeric />
          <TextField state={state} name="elevacion" label="Elevación (m)" stored={draft.elevation} numeric />
        </div>
      </Section>
      <div className="px-6 py-5">
        <MultiPicker
          name="cercano"
          label="Hitos cercanos"
          initial={draft.nearby}
          options={landmarkOptions}
          placeholder="Agregar un hito cercano…"
          emptyText="Sin hitos cercanos."
        />
      </div>
      <div className="px-6">
        <FormResult state={state} />
      </div>
      <div className="mt-auto flex justify-end gap-2 border-t border-line px-6 py-4">
        <button type="submit" disabled={pending} className={buttonClass("primary")}>
          Guardar parada
        </button>
      </div>
    </form>
  );
}
