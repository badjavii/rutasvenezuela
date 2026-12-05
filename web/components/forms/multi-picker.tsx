"use client";
/**
 * @file multi-picker.tsx
 * @brief Selector múltiple de registros existentes mediante campos ocultos.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */

import { useState } from "react";
import type { ChangeEvent } from "react";
import { Icon } from "@/components/ui/icon";

// Varios registros elegidos de una lista cerrada (guías adscritos a una ruta fija,
// HU-28): se agregan con un selector que solo ofrece los registrados y se quitan
// desde su ficha. Cada elegido viaja como un campo oculto.

export interface PickerOption {
  value: string;
  label: string;
  detail: string;
}

export interface MultiPickerProps {
  name: string;
  label: string;
  initial: PickerOption[];
  options: PickerOption[];
  placeholder: string;
  help?: string;
  emptyText: string;
  // Etiqueta con el estilo de un campo del formulario (y su asterisco si es
  // obligatorio) en vez del de un título de sección.
  field?: { required: boolean };
}

/**
 * Permite seleccionar registros existentes y enviarlos como campos de formulario.
 * @param props - Datos y acciones proporcionados por el componente contenedor.
 */
export function MultiPicker(props: MultiPickerProps) {
  const [chosen, setChosen] = useState<PickerOption[]>(props.initial);

  const chosenValues = new Set<string>();
  for (const option of chosen) {
    chosenValues.add(option.value);
  }
  const available: PickerOption[] = [];
  for (const option of props.options) {
    if (!chosenValues.has(option.value)) {
      available.push(option);
    }
  }

  function handleAdd(event: ChangeEvent<HTMLSelectElement>): void {
    const value = event.target.value;
    for (const option of props.options) {
      if (option.value === value) {
        const picked = option;
        function append(previous: PickerOption[]): PickerOption[] {
          return [...previous, picked];
        }
        setChosen(append);
      }
    }
    event.target.value = "";
  }

  function renderChosen(option: PickerOption) {
    function handleRemove(): void {
      function remove(previous: PickerOption[]): PickerOption[] {
        const result: PickerOption[] = [];
        for (const current of previous) {
          if (current.value !== option.value) {
            result.push(current);
          }
        }
        return result;
      }
      setChosen(remove);
    }
    return (
      <li key={option.value} className="flex items-center gap-2.5 rounded-[10px] border border-line bg-surface px-3 py-2">
        <span className="grid h-[30px] w-[30px] flex-none place-items-center rounded-full bg-track text-ink-2">
          <Icon name="users" size={15} />
        </span>
        <span className="min-w-0 flex-1 text-[13.5px] font-medium">
          {option.label}
          <span className="block truncate text-xs font-normal text-muted">{option.detail}</span>
        </span>
        <button type="button" onClick={handleRemove} title="Quitar" aria-label={"Quitar " + option.label} className="grid h-7 w-7 place-items-center rounded-md text-muted hover:bg-side">
          <Icon name="x" size={15} />
        </button>
        <input type="hidden" name={props.name} value={option.value} />
      </li>
    );
  }

  function renderOption(option: PickerOption) {
    return (
      <option key={option.value} value={option.value}>
        {option.label} · {option.detail}
      </option>
    );
  }

  return (
    <fieldset className="grid gap-2">
      {props.field === undefined && <legend className="mb-1.5 text-[11px] font-semibold uppercase tracking-wider text-faint">{props.label}</legend>}
      {props.field !== undefined && (
        <legend className="mb-1.5 text-[13px] font-medium text-ink-2">
          {props.label}
          {props.field.required && <span className="text-crit"> *</span>}
        </legend>
      )}
      {chosen.length === 0 && <p className="text-[13px] text-muted">{props.emptyText}</p>}
      {chosen.length > 0 && <ul className="grid gap-2 sm:grid-cols-2">{chosen.map(renderChosen)}</ul>}
      <select
        aria-label={props.placeholder}
        defaultValue=""
        onChange={handleAdd}
        disabled={available.length === 0}
        className="h-9 w-full rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px]"
      >
        <option value="">{props.placeholder}</option>
        {available.map(renderOption)}
      </select>
      {props.help && <span className="text-xs text-muted">{props.help}</span>}
    </fieldset>
  );
}
