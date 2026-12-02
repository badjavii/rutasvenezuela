"use client";

import type { ChangeEvent } from "react";
import { sentenceCase } from "@/lib/catalog-values";

// Modo de transporte para el desvío de una ruta fija (VA-2, criterio 2). Es un
// formulario GET: al cambiar, la página vuelve a pedir los tramos con ese modo.
// `keep` conserva otros parámetros de la URL (un formulario GET descarta los de action).

export function ModeSelect(props: { action: string; current: string; options: string[]; label: string; keep: Record<string, string> }) {
  function handleChange(event: ChangeEvent<HTMLSelectElement>): void {
    const owner = event.currentTarget.form;
    if (owner !== null) {
      owner.requestSubmit();
    }
  }

  function renderKept(entry: [string, string]) {
    return <input key={entry[0]} type="hidden" name={entry[0]} value={entry[1]} />;
  }

  function renderOption(value: string) {
    return (
      <option key={value} value={value}>
        {sentenceCase(value)}
      </option>
    );
  }

  return (
    <form action={props.action}>
      {Object.entries(props.keep).map(renderKept)}
      <label className="flex items-center gap-2 text-[12.5px] text-muted">
        {props.label}
        <select name="modo" defaultValue={props.current} onChange={handleChange} className="h-8 rounded-[8px] border border-line bg-surface px-2 text-[13px] text-ink">
          {props.options.map(renderOption)}
        </select>
      </label>
    </form>
  );
}
