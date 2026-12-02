"use client";

import { useState } from "react";
import type { ChangeEvent } from "react";
import { classNames } from "@/lib/class-names";
import { municipalitiesOf } from "@/lib/territory";
import type { TerritoryOption } from "@/lib/territory";

// Filtros de RP-3 (criterios 3 y 5): fechas de inicio del recorrido, y estado y
// municipio entre los de competencia. El municipio se elige dentro del estado elegido.
// Es un formulario GET: los filtros quedan en la URL.

export interface RouteFlowFiltersProps {
  action: string;
  competence: TerritoryOption[];
  from: string;
  to: string;
  error: string;
  state: string;
  municipality: string;
}

const CONTROL = "num h-9 rounded-[9px] border bg-surface px-2.5 text-[13.5px] text-ink outline-none focus:border-accent";
const LABEL = "grid min-w-[9rem] flex-1 gap-1.5 text-[12px] font-medium text-muted sm:flex-none";

function renderOption(value: string) {
  return (
    <option key={value} value={value}>
      {value}
    </option>
  );
}

function stateName(territory: TerritoryOption): string {
  return territory.state;
}

export function RouteFlowFiltersForm(props: RouteFlowFiltersProps) {
  const [state, setState] = useState(props.state);
  const [municipality, setMunicipality] = useState(props.municipality);

  function handleState(event: ChangeEvent<HTMLSelectElement>): void {
    setState(event.target.value);
    setMunicipality("");
  }

  function handleMunicipality(event: ChangeEvent<HTMLSelectElement>): void {
    setMunicipality(event.target.value);
  }

  let dateBorder = "border-line";
  if (props.error !== "") {
    dateBorder = "border-crit";
  }

  return (
    <form action={props.action} className="flex flex-wrap items-end gap-3 rounded-[12px] border border-line bg-surface p-3.5">
      <fieldset className="grid gap-1.5">
        <legend className="mb-1.5 text-[12px] font-medium text-muted">Fecha de inicio del recorrido</legend>
        <div className="flex flex-wrap items-center gap-1.5">
          <input type="date" name="desde" aria-label="Desde" defaultValue={props.from} className={classNames(CONTROL, dateBorder)} />
          <span className="text-[13px] text-muted">a</span>
          <input type="date" name="hasta" aria-label="Hasta" defaultValue={props.to} className={classNames(CONTROL, dateBorder)} />
        </div>
      </fieldset>
      <label className={LABEL}>
        Estado
        <select name="estado" value={state} onChange={handleState} className={classNames(CONTROL, "w-full border-line font-sans sm:w-48")}>
          <option value="">Todos</option>
          {props.competence.map(stateName).map(renderOption)}
        </select>
      </label>
      <label className={LABEL}>
        Municipio
        <select
          name="municipio"
          value={municipality}
          onChange={handleMunicipality}
          disabled={state === ""}
          className={classNames(CONTROL, "w-full border-line font-sans disabled:text-faint sm:w-48")}
        >
          <option value="">Todos</option>
          {municipalitiesOf(props.competence, state).map(renderOption)}
        </select>
      </label>
      <button type="submit" className="h-9 rounded-[9px] border border-line bg-surface px-3 text-[13px] font-medium hover:bg-side">
        Aplicar
      </button>
      {props.error !== "" && (
        <p role="alert" className="basis-full text-[13px] text-crit">
          {props.error}
        </p>
      )}
    </form>
  );
}
