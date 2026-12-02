"use client";

import { useState } from "react";
import type { ChangeEvent } from "react";
import { Badge } from "@/components/ui/badge";
import { Icon } from "@/components/ui/icon";
import { classNames } from "@/lib/class-names";

// Secuencia ordenada de elementos (hitos de una ruta dinámica; hitos y paradas de una
// ruta fija, con una sola numeración). Se agrega buscando, se ordena con subir y bajar
// y se envía como un campo oculto por elemento, en orden. El primero es el origen y el
// último el destino.

export interface SequenceItem {
  value: string;
  label: string;
  detail: string;
  kind?: string;
}

export interface SequenceEditorProps {
  name: string;
  label: string;
  initialItems: SequenceItem[];
  options: SequenceItem[];
  searchPlaceholder: string;
  help?: string;
  error?: string;
}

const MAX_MATCHES = 6;
const ICON_BUTTON = "grid h-7 w-7 place-items-center rounded-md text-muted hover:bg-side disabled:opacity-30";

function normalize(text: string): string {
  return text.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
}

function move(items: SequenceItem[], from: number, to: number): SequenceItem[] {
  const result = items.slice();
  const [item] = result.splice(from, 1);
  result.splice(to, 0, item);
  return result;
}

export function SequenceEditor(props: SequenceEditorProps) {
  const [items, setItems] = useState<SequenceItem[]>(props.initialItems);
  const [query, setQuery] = useState<string>("");

  const chosen = new Set<string>();
  for (const item of items) {
    chosen.add(item.value);
  }

  const matches: SequenceItem[] = [];
  const needle = normalize(query.trim());
  if (needle !== "") {
    for (const option of props.options) {
      if (matches.length < MAX_MATCHES && !chosen.has(option.value) && normalize(option.label + " " + option.detail).includes(needle)) {
        matches.push(option);
      }
    }
  }

  function handleQuery(event: ChangeEvent<HTMLInputElement>): void {
    setQuery(event.target.value);
  }

  function renderMatch(option: SequenceItem) {
    function handleAdd(): void {
      function append(previous: SequenceItem[]): SequenceItem[] {
        return [...previous, option];
      }
      setItems(append);
      setQuery("");
    }
    return (
      <li key={option.value}>
        <button type="button" onClick={handleAdd} className="flex w-full items-center justify-between gap-3 px-3 py-2 text-left text-[13.5px] hover:bg-side">
          <span>
            {option.label}
            <span className="block text-xs text-muted">{option.detail}</span>
          </span>
          <Icon name="plus" size={15} />
        </button>
      </li>
    );
  }

  function renderItem(item: SequenceItem, index: number) {
    function handleUp(): void {
      function apply(previous: SequenceItem[]): SequenceItem[] {
        return move(previous, index, index - 1);
      }
      setItems(apply);
    }
    function handleDown(): void {
      function apply(previous: SequenceItem[]): SequenceItem[] {
        return move(previous, index, index + 1);
      }
      setItems(apply);
    }
    function handleRemove(): void {
      function apply(previous: SequenceItem[]): SequenceItem[] {
        const result = previous.slice();
        result.splice(index, 1);
        return result;
      }
      setItems(apply);
    }

    let role = null;
    if (items.length > 1 && index === 0) {
      role = <Badge tone="line">Origen</Badge>;
    }
    if (items.length > 1 && index === items.length - 1) {
      role = <Badge tone="line">Destino</Badge>;
    }

    return (
      <li key={item.value} className="flex items-center gap-3 border-b border-line-2 px-3 py-2.5 last:border-b-0">
        <span className="num grid h-6 w-6 flex-none place-items-center rounded-full bg-ink text-[11.5px] font-semibold text-surface">{index + 1}</span>
        <span className="min-w-0 flex-1 text-[13.5px]">
          {item.label}
          <span className="block text-xs text-muted">{item.detail}</span>
        </span>
        {item.kind && <span className="hidden w-14 text-xs text-muted sm:block">{item.kind}</span>}
        {role}
        <span className="flex gap-0.5">
          <button type="button" onClick={handleUp} disabled={index === 0} aria-label={"Subir " + item.label} className={ICON_BUTTON}>
            <span className="-rotate-90">
              <Icon name="chevron-right" size={15} />
            </span>
          </button>
          <button type="button" onClick={handleDown} disabled={index === items.length - 1} aria-label={"Bajar " + item.label} className={ICON_BUTTON}>
            <span className="rotate-90">
              <Icon name="chevron-right" size={15} />
            </span>
          </button>
          <button type="button" onClick={handleRemove} aria-label={"Quitar " + item.label} className={ICON_BUTTON}>
            <Icon name="x" size={15} />
          </button>
        </span>
        <input type="hidden" name={props.name} value={item.value} />
      </li>
    );
  }

  let errorId: string | undefined = undefined;
  if (props.error) {
    errorId = props.name + "-error";
  }

  return (
    <fieldset className="grid gap-1.5" aria-describedby={errorId}>
      <legend className="mb-1.5 text-[13px] font-medium text-ink-2">
        {props.label}
        <span className="text-crit"> *</span>
      </legend>
      <div className={classNames("overflow-hidden rounded-[10px] border bg-surface", props.error && "border-crit", !props.error && "border-line")}>
        {items.length > 0 && <ol>{items.map(renderItem)}</ol>}
        <div className={classNames("relative p-2", items.length > 0 && "border-t border-line-2")}>
          <span className="pointer-events-none absolute left-5 top-[26px] -translate-y-1/2 text-faint">
            <Icon name="search" size={15} />
          </span>
          <input
            type="search"
            value={query}
            onChange={handleQuery}
            placeholder={props.searchPlaceholder}
            aria-label={props.searchPlaceholder}
            className="h-9 w-full rounded-[8px] border border-line bg-paper pl-9 pr-3 text-[13.5px] outline-none focus:border-accent"
          />
          {matches.length > 0 && <ul className="mt-1.5 overflow-hidden rounded-[8px] border border-line">{matches.map(renderMatch)}</ul>}
          {needle !== "" && matches.length === 0 && <p className="px-1 pt-2 text-xs text-muted">Nada coincide con «{query.trim()}».</p>}
        </div>
      </div>
      {props.error && (
        <span id={errorId} className="text-[12.5px] text-crit">
          {props.error}
        </span>
      )}
      {!props.error && props.help && <span className="text-xs text-muted">{props.help}</span>}
    </fieldset>
  );
}
