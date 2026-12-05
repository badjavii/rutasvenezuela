"use client";
/**
 * @file territory-selects.tsx
 * @brief Selectores dependientes de estado y municipio.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */

import { useState } from "react";
import type { ChangeEvent } from "react";
import { municipalitiesOf } from "@/lib/territory";
import type { TerritoryOption } from "@/lib/territory";

// Estado y municipio de un registro (vía, V16). El municipio se elige entre los del
// estado elegido.

export interface TerritorySelectsProps {
  territories: TerritoryOption[];
  state: string;
  municipality: string;
  className: string;
}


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

/**
 * Actualiza las opciones municipales al cambiar de estado.
 */
export function TerritorySelects({ territories, state, municipality, className }: TerritorySelectsProps) {
  const [chosenState, setChosenState] = useState<string>(state);
  const [chosenMunicipality, setChosenMunicipality] = useState<string>(municipality);

  function handleState(event: ChangeEvent<HTMLSelectElement>): void {
    setChosenState(event.target.value);
    setChosenMunicipality("");
  }

  function handleMunicipality(event: ChangeEvent<HTMLSelectElement>): void {
    setChosenMunicipality(event.target.value);
  }

  const label = "grid gap-1.5 text-[13px] font-medium text-ink-2";
  return (
    <div className="grid gap-3 sm:grid-cols-2">
      <label className={label}>
        <span>
          Estado<span className="text-crit"> *</span>
        </span>
        <select name="estado" value={chosenState} onChange={handleState} required className={className}>
          <option value="">Elige un estado</option>
          {territories.map(stateName).map(renderOption)}
        </select>
      </label>
      <label className={label}>
        <span>
          Municipio<span className="text-crit"> *</span>
        </span>
        <select name="municipio" value={chosenMunicipality} onChange={handleMunicipality} required className={className}>
          <option value="">Elige un municipio</option>
          {municipalitiesOf(territories, chosenState).map(renderOption)}
        </select>
      </label>
    </div>
  );
}
