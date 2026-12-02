"use client";

import { useState } from "react";
import type { ChangeEvent } from "react";
import { classNames } from "@/lib/class-names";
import type { TerritoryOption, TerritoryScope } from "@/server/routes/explore-filters";

// "Buscar por" municipio o estado (HU-03, criterio 1). Al cambiar de estado, la lista
// de municipios se limita a los de ese estado.

export interface TerritoryPickerProps {
  territories: TerritoryOption[];
  scope: TerritoryScope;
  state: string;
  municipality: string;
}

const FIELD = "h-9 w-full rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px]";

function municipalitiesOf(territories: TerritoryOption[], state: string): string[] {
  for (const territory of territories) {
    if (territory.state === state) {
      return territory.municipalities;
    }
  }
  return [];
}

export function TerritoryPicker(props: TerritoryPickerProps) {
  const [scope, setScope] = useState<TerritoryScope>(props.scope);
  const [state, setState] = useState<string>(props.state);
  const [municipality, setMunicipality] = useState<string>(props.municipality);

  function handleScope(event: ChangeEvent<HTMLInputElement>): void {
    if (event.target.value === "estado") {
      setScope("estado");
    } else {
      setScope("municipio");
    }
  }

  function handleState(event: ChangeEvent<HTMLSelectElement>): void {
    setState(event.target.value);
    setMunicipality("");
  }

  function handleMunicipality(event: ChangeEvent<HTMLSelectElement>): void {
    setMunicipality(event.target.value);
  }

  function renderScope(value: TerritoryScope, label: string) {
    const checked = scope === value;
    return (
      <label
        key={value}
        className={classNames(
          "cursor-pointer rounded-[7px] px-3 py-1.5 text-[13px] font-medium",
          checked && "bg-surface text-ink shadow-[0_1px_2px_rgba(0,0,0,.08)]",
          !checked && "text-muted",
        )}
      >
        <input type="radio" name="ambito" value={value} checked={checked} onChange={handleScope} className="sr-only" />
        {label}
      </label>
    );
  }

  function renderState(territory: TerritoryOption) {
    return (
      <option key={territory.state} value={territory.state}>
        {territory.state}
      </option>
    );
  }

  function renderMunicipality(name: string) {
    return (
      <option key={name} value={name}>
        {name}
      </option>
    );
  }

  return (
    <>
      <fieldset className="grid gap-1.5">
        <legend className="mb-1.5 text-[13px] font-medium text-ink-2">Buscar por</legend>
        <div className="inline-flex rounded-[9px] bg-track p-[3px]">
          {renderScope("municipio", "Municipio")}
          {renderScope("estado", "Estado")}
        </div>
      </fieldset>
      <label className="grid gap-1.5 text-[13px] font-medium text-ink-2">
        Estado
        <select name="estado" value={state} onChange={handleState} required className={FIELD}>
          <option value="">Elige un estado</option>
          {props.territories.map(renderState)}
        </select>
      </label>
      {scope === "municipio" && (
        <label className="grid gap-1.5 text-[13px] font-medium text-ink-2">
          Municipio
          <select name="municipio" value={municipality} onChange={handleMunicipality} required className={FIELD}>
            <option value="">Elige un municipio</option>
            {municipalitiesOf(props.territories, state).map(renderMunicipality)}
          </select>
        </label>
      )}
    </>
  );
}
