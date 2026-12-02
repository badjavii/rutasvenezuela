"use client";

import { useActionState } from "react";
import { FieldError, FormResult } from "@/components/forms/form-feedback";
import { TerritorySelects } from "@/components/forms/territory-selects";
import { buttonClass } from "@/components/ui/button";
import { ROAD_STATUSES, ROAD_TYPES, TRAVEL_MODES, sentenceCase } from "@/lib/catalog-values";
import { classNames } from "@/lib/class-names";
import { INITIAL_FORM_STATE, fieldError, submittedListOr, submittedOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";
import type { RoadKey } from "@/lib/segment-key";
import type { TerritoryOption } from "@/lib/territory";

// Formulario de una vía (HU-15.1 y HU-15.3): nombre, municipio y estado, tipo, modos de
// recorrido permitidos, condiciones del terreno y estado de la vía. El nombre es único
// en su municipio y estado; el gestor responde si se repite.

export interface RoadDraft {
  key: RoadKey;
  type: string;
  modes: string[];
  terrain: string;
  status: string;
}

export interface RoadFormProps {
  action: FormAction;
  road: RoadDraft | null;
  territories: TerritoryOption[];
}

const INPUT = "h-9 w-full rounded-[9px] border bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent";
const LABEL = "grid gap-1.5 text-[13px] font-medium text-ink-2";

function inputClass(error: string): string {
  return classNames(INPUT, error !== "" && "border-crit", error === "" && "border-line");
}

export function RoadForm({ action, road, territories }: RoadFormProps) {
  const [state, formAction, pending] = useActionState(action, INITIAL_FORM_STATE);

  let name = "";
  let roadState = "";
  let municipality = "";
  let type = "";
  let modes: string[] = [];
  let terrain = "";
  let status = "habilitada";
  if (road !== null) {
    name = road.key.name;
    roadState = road.key.state;
    municipality = road.key.municipality;
    type = road.type;
    modes = road.modes;
    terrain = road.terrain;
    status = road.status;
  }
  const nameError = fieldError(state, "nombre");
  const modesError = fieldError(state, "modo");

  function renderType(value: string) {
    return (
      <option key={value} value={value}>
        {sentenceCase(value)}
      </option>
    );
  }

  function renderMode(value: string) {
    return (
      <label key={value} className="flex items-center gap-2 text-[13.5px]">
        <input type="checkbox" name="modo" value={value} defaultChecked={submittedListOr(state, "modo", modes).includes(value)} className="h-4 w-4 accent-accent" />
        {sentenceCase(value)}
      </label>
    );
  }

  function renderStatus(value: string) {
    return (
      <label
        key={value}
        className="flex cursor-pointer items-center gap-2 rounded-[10px] border border-line px-3 py-2.5 text-[13.5px] has-[:checked]:border-accent-line has-[:checked]:bg-accent-soft"
      >
        <input type="radio" name="estado_via" value={value} defaultChecked={value === submittedOr(state, "estado_via", status)} className="accent-accent" />
        {sentenceCase(value)}
      </label>
    );
  }

  return (
    <form action={formAction} className="flex h-full flex-col">
      <div className="grid gap-4 px-6 py-5">
        {road !== null && (
          <>
            <input type="hidden" name="via_estado" value={road.key.state} />
            <input type="hidden" name="via_municipio" value={road.key.municipality} />
            <input type="hidden" name="via_nombre" value={road.key.name} />
          </>
        )}
        <label className={LABEL}>
          <span>
            Nombre<span className="text-crit"> *</span>
          </span>
          <input
            name="nombre"
            required
            maxLength={100}
            defaultValue={submittedOr(state, "nombre", name)}
            aria-invalid={nameError !== ""}
            aria-describedby="nombre-error"
            className={inputClass(nameError)}
          />
          <FieldError id="nombre-error" message={nameError} />
        </label>
        <TerritorySelects
          territories={territories}
          state={submittedOr(state, "estado", roadState)}
          municipality={submittedOr(state, "municipio", municipality)}
          className={inputClass("")}
        />
        <label className={LABEL}>
          <span>
            Tipo<span className="text-crit"> *</span>
          </span>
          <select name="tipo" required defaultValue={submittedOr(state, "tipo", type)} className={inputClass("")}>
            <option value="">Elige el tipo</option>
            {ROAD_TYPES.map(renderType)}
          </select>
        </label>
        <fieldset className="grid gap-2" aria-describedby="modo-error">
          <legend className="mb-1.5 text-[13px] font-medium text-ink-2">
            Modos de recorrido permitidos<span className="text-crit"> *</span>
          </legend>
          <div className="grid gap-2 sm:grid-cols-2">{TRAVEL_MODES.map(renderMode)}</div>
          <FieldError id="modo-error" message={modesError} />
        </fieldset>
        <label className={LABEL}>
          <span>
            Condiciones del terreno<span className="text-crit"> *</span>
          </span>
          <input name="terreno" required maxLength={100} defaultValue={submittedOr(state, "terreno", terrain)} className={inputClass("")} />
        </label>
        <fieldset className="grid gap-2">
          <legend className="mb-1.5 text-[13px] font-medium text-ink-2">Estado de la vía</legend>
          <div className="grid gap-2 sm:grid-cols-2">{ROAD_STATUSES.map(renderStatus)}</div>
        </fieldset>
        <FormResult state={state} />
      </div>
      <div className="mt-auto flex justify-end gap-2 border-t border-line px-6 py-4">
        <button type="submit" disabled={pending} className={buttonClass("primary")}>
          Guardar vía
        </button>
      </div>
    </form>
  );
}
