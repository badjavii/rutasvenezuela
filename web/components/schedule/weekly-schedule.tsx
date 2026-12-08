"use client";

import { useRef, useState } from "react";
import type { ChangeEvent } from "react";
import { Icon } from "@/components/ui/icon";
import { classNames } from "@/lib/class-names";
import { WEEK_DAYS, encodeEntry, expandSchedule } from "@/lib/schedule";
import type { ScheduleRow, WeekDay } from "@/lib/schedule";

// Horario semanal por franjas (V14, V16, V18). Cada franja marca días y una hora de
// apertura y de cierre. Al enviar el formulario, cada día marcado viaja como un campo
// oculto "dia|apertura|cierre", que la server action lee con decodeEntry.

const DAY_LETTERS: Record<WeekDay, string> = {
  lunes: "L",
  martes: "M",
  miércoles: "X",
  jueves: "J",
  viernes: "V",
  sábado: "S",
  domingo: "D",
};

// Días a la izquierda y las dos horas a la derecha. Depende del ancho del propio
// componente (consulta de contenedor), no de la pantalla: si es angosto, los días
// ocupan su propia línea.
const ROW_GRID = "grid grid-cols-[minmax(0,1fr)_minmax(0,1fr)_32px] gap-2 @xl:grid-cols-[minmax(0,1fr)_132px_132px_32px]";

interface EditableRow extends ScheduleRow {
  id: number;
}

export interface WeeklyScheduleProps {
  preserveExactTimes?: boolean;
  name: string;
  label: string;
  initialRows: ScheduleRow[];
  help?: string;
  disabled?: boolean;
}

function toEditable(rows: ScheduleRow[]): EditableRow[] {
  const result: EditableRow[] = [];
  let id = 0;
  for (const row of rows) {
    result.push({ id: id, days: row.days.slice(), opens: row.opens, closes: row.closes });
    id += 1;
  }
  return result;
}

function toggleDay(days: WeekDay[], day: WeekDay): WeekDay[] {
  if (days.includes(day)) {
    const kept: WeekDay[] = [];
    for (const current of days) {
      if (current !== day) {
        kept.push(current);
      }
    }
    return kept;
  }
  const added: WeekDay[] = [];
  for (const current of WEEK_DAYS) {
    if (current === day || days.includes(current)) {
      added.push(current);
    }
  }
  return added;
}

export function WeeklySchedule({ name, label, initialRows, help, disabled, preserveExactTimes }: WeeklyScheduleProps) {
  // El catálogo admite 24:00 y microsegundos, que el control time del navegador no conserva.
  let inputType = "time";
  if (preserveExactTimes) inputType = "text";
  const [rows, setRows] = useState<EditableRow[]>(toEditable(initialRows));
  const nextId = useRef<number>(initialRows.length);

  function updateRow(id: number, change: Partial<ScheduleRow>): void {
    function apply(previous: EditableRow[]): EditableRow[] {
      const result: EditableRow[] = [];
      for (const row of previous) {
        if (row.id === id) {
          result.push({ ...row, ...change });
        } else {
          result.push(row);
        }
      }
      return result;
    }
    setRows(apply);
  }

  function handleAdd(): void {
    const id = nextId.current;
    nextId.current += 1;
    function append(previous: EditableRow[]): EditableRow[] {
      return [...previous, { id: id, days: [], opens: "08:00", closes: "17:00" }];
    }
    setRows(append);
  }

  function renderRow(row: EditableRow) {
    function handleRemove(): void {
      function remove(previous: EditableRow[]): EditableRow[] {
        const result: EditableRow[] = [];
        for (const current of previous) {
          if (current.id !== row.id) {
            result.push(current);
          }
        }
        return result;
      }
      setRows(remove);
    }

    function handleOpens(event: ChangeEvent<HTMLInputElement>): void {
      updateRow(row.id, { opens: event.target.value });
    }

    function handleCloses(event: ChangeEvent<HTMLInputElement>): void {
      updateRow(row.id, { closes: event.target.value });
    }

    function renderDay(day: WeekDay) {
      const pressed = row.days.includes(day);
      function handleToggle(): void {
        updateRow(row.id, { days: toggleDay(row.days, day) });
      }
      return (
        <button
          key={day}
          type="button"
          title={day}
          aria-label={day}
          aria-pressed={pressed}
          disabled={disabled}
          onClick={handleToggle}
          className={classNames(
            "grid h-7 w-7 place-items-center rounded-[7px] border text-xs font-medium",
            pressed && "border-accent-line bg-accent-soft text-accent-2",
            !pressed && "border-line bg-surface text-muted",
          )}
        >
          {DAY_LETTERS[day]}
        </button>
      );
    }

    return (
      <div key={row.id} className={ROW_GRID + " items-end border-b border-line-2 pb-2 @xl:items-center @xl:border-0 @xl:pb-0"}>
        <div className="col-span-3 flex flex-wrap gap-1 @xl:col-span-1">{WEEK_DAYS.map(renderDay)}</div>
        <label className="grid gap-1">
          <span className="text-xs text-muted @xl:hidden">Abre</span>
          <input
            type={inputType}
            aria-label="Abre"
            value={row.opens}
            disabled={disabled}
            onChange={handleOpens}
            className="num h-9 w-full rounded-[9px] border border-line bg-surface px-2 text-[13px]"
          />
        </label>
        <label className="grid gap-1">
          <span className="text-xs text-muted @xl:hidden">Cierra</span>
          <input
            type={inputType}
            aria-label="Cierra"
            value={row.closes}
            disabled={disabled}
            onChange={handleCloses}
            className="num h-9 w-full rounded-[9px] border border-line bg-surface px-2 text-[13px]"
          />
        </label>
        <button
          type="button"
          title="Quitar franja"
          aria-label="Quitar franja"
          disabled={disabled}
          onClick={handleRemove}
          className="grid h-8 w-8 place-items-center rounded-lg text-muted hover:bg-side"
        >
          <Icon name="x" size={16} />
        </button>
      </div>
    );
  }

  function renderHidden(value: string) {
    return <input key={value} type="hidden" name={name} value={value} />;
  }

  const encoded: string[] = [];
  if (!disabled) {
    for (const entry of expandSchedule(rows)) {
      encoded.push(encodeEntry(entry));
    }
  }

  return (
    <fieldset className="@container grid gap-2" disabled={disabled}>
      <legend className="mb-1.5 text-[13px] font-medium text-ink-2">{label}</legend>
      <div className={ROW_GRID + " hidden text-xs font-medium text-muted @xl:grid"}>
        <span>Días</span>
        <span>Abre</span>
        <span>Cierra</span>
        <span />
      </div>
      {rows.map(renderRow)}
      <button
        type="button"
        onClick={handleAdd}
        className="inline-flex items-center gap-1 justify-self-start py-1 text-[12.5px] text-muted hover:text-ink"
      >
        <Icon name="plus" size={14} />
        Agregar franja
      </button>
      {help && <span className="text-xs text-muted">{help}</span>}
      {encoded.map(renderHidden)}
    </fieldset>
  );
}
