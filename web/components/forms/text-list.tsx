"use client";

import { useState } from "react";
import type { ChangeEvent, KeyboardEvent } from "react";
import { FieldError } from "@/components/forms/form-feedback";
import { Icon } from "@/components/ui/icon";
import { classNames } from "@/lib/class-names";
import { addListItem } from "@/lib/text-list";

// Lista de valores de texto libre (idiomas y especialidades del guía, HU-29.1): se
// escribe uno y se agrega con el botón o con Enter, y se quita desde su ficha. Cada
// valor viaja como un campo oculto con el mismo nombre.

export interface TextListProps {
  name: string;
  label: string;
  initial: string[];
  maxLength: number;
  placeholder: string;
  required?: boolean;
  error?: string;
  help?: string;
}

export function TextList(props: TextListProps) {
  const [items, setItems] = useState<string[]>(props.initial);
  const [draft, setDraft] = useState("");
  const [localError, setLocalError] = useState("");
  const errorId = props.name + "-error";

  let error = localError;
  if (error === "" && props.error !== undefined) {
    error = props.error;
  }

  function add(): void {
    const result = addListItem(items, draft, props.maxLength);
    setLocalError(result.error);
    if (result.error === "") {
      setItems(result.list);
      setDraft("");
    }
  }

  function handleKeyDown(event: KeyboardEvent<HTMLInputElement>): void {
    if (event.key === "Enter") {
      event.preventDefault();
      add();
    }
  }

  function handleChange(event: ChangeEvent<HTMLInputElement>): void {
    setDraft(event.target.value);
    setLocalError("");
  }

  function renderItem(item: string) {
    function handleRemove(): void {
      function remove(previous: string[]): string[] {
        const result: string[] = [];
        for (const current of previous) {
          if (current !== item) {
            result.push(current);
          }
        }
        return result;
      }
      setItems(remove);
    }
    return (
      <li key={item} className="flex items-center gap-1 rounded-full border border-line bg-surface py-0.5 pl-3 pr-1 text-[13px]">
        {item}
        <button type="button" onClick={handleRemove} aria-label={"Quitar " + item} className="grid h-6 w-6 place-items-center rounded-full text-muted hover:bg-side hover:text-ink">
          <Icon name="x" size={13} />
        </button>
        <input type="hidden" name={props.name} value={item} />
      </li>
    );
  }

  return (
    <fieldset className="grid gap-2" aria-describedby={errorId}>
      <legend className="mb-1.5 text-[13px] font-medium text-ink-2">
        {props.label}
        {props.required === true && <span className="text-crit"> *</span>}
      </legend>
      {items.length > 0 && <ul className="flex flex-wrap gap-1.5">{items.map(renderItem)}</ul>}
      <div className="flex gap-2">
        <input
          value={draft}
          onChange={handleChange}
          onKeyDown={handleKeyDown}
          placeholder={props.placeholder}
          aria-label={props.placeholder}
          aria-invalid={error !== ""}
          className={classNames(
            "h-9 min-w-0 flex-1 rounded-[9px] border bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent",
            error !== "" && "border-crit",
            error === "" && "border-line",
          )}
        />
        <button type="button" onClick={add} className="inline-flex h-9 items-center gap-1.5 rounded-[9px] border border-line px-3 text-[13px] font-medium text-ink-2 hover:bg-side">
          <Icon name="plus" size={14} />
          Agregar
        </button>
      </div>
      <FieldError id={errorId} message={error} />
      {props.help && <span className="text-xs text-muted">{props.help}</span>}
    </fieldset>
  );
}
