"use client";

import { useActionState } from "react";
import Link from "next/link";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import { FieldError, FormResult } from "@/components/forms/form-feedback";
import { MultiPicker } from "@/components/forms/multi-picker";
import type { PickerOption } from "@/components/forms/multi-picker";
import { SequenceEditor } from "@/components/forms/sequence-editor";
import type { SequenceItem } from "@/components/forms/sequence-editor";
import { buttonClass } from "@/components/ui/button";
import { sentenceCase } from "@/lib/catalog-values";
import { classNames } from "@/lib/class-names";
import { splitDuration } from "@/lib/duration";
import { INITIAL_FORM_STATE, fieldError, submittedOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";
import type { RouteKey } from "@/lib/route-links";

// Editor de una ruta fija (HU-17.1 y HU-17.3) y de sus guías adscritos (HU-28).
// Secuencia de hitos y paradas con una sola numeración; duración, mejor horario y
// dificultad son obligatorios en la fija (RR-107). El gestor valida la secuencia
// (origen y destino son hitos, órdenes sin repetir) y el nombre único por origen.

export interface FixedRouteDraft {
  key: RouteKey;
  elements: SequenceItem[];
  durationMinutes: number;
  bestStart: string;
  difficulty: string;
  guides: PickerOption[];
}

export interface FixedRouteEditorProps {
  action: FormAction;
  deleteAction: FormAction;
  route: FixedRouteDraft | null;
  elementOptions: SequenceItem[];
  guideOptions: PickerOption[];
  difficulties: string[];
  cancelHref: string;
}

const FORM_ID = "fixed-route-form";
const INPUT = "h-9 w-full rounded-[9px] border bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent";
const LABEL = "grid gap-1.5 text-[13px] font-medium text-ink-2";

function inputClass(error: string): string {
  return classNames(INPUT, error !== "" && "border-crit", error === "" && "border-line");
}

function Required() {
  return <span className="text-crit"> *</span>;
}

export function FixedRouteEditor(props: FixedRouteEditorProps) {
  const { route } = props;
  const [state, formAction, pending] = useActionState(props.action, INITIAL_FORM_STATE);

  let name = "";
  let elements: SequenceItem[] = [];
  let durationMinutes: number | null = null;
  let bestStart = "";
  let difficulty = "";
  let guides: PickerOption[] = [];
  if (route !== null) {
    name = route.key.name;
    elements = route.elements;
    durationMinutes = route.durationMinutes;
    bestStart = route.bestStart;
    difficulty = route.difficulty;
    guides = route.guides;
  }
  const duration = splitDuration(durationMinutes);
  const nameError = fieldError(state, "nombre");
  const durationError = fieldError(state, "duracion");
  const startError = fieldError(state, "mejor_horario");
  const difficultyError = fieldError(state, "dificultad");

  function renderDifficulty(value: string) {
    return (
      <option key={value} value={value}>
        {sentenceCase(value)}
      </option>
    );
  }

  let title = "Registrar ruta fija";
  if (route !== null) {
    title = route.key.name;
  }

  return (
    <div className="rounded-[14px] border border-line bg-surface p-5 sm:px-6">
      <form id={FORM_ID} action={formAction} className="grid gap-5">
        <h3 className="text-[15px] font-semibold">{title}</h3>
        {route !== null && (
          <>
            <input type="hidden" name="ruta_estado" value={route.key.state} />
            <input type="hidden" name="ruta_municipio" value={route.key.municipality} />
            <input type="hidden" name="ruta_nombre" value={route.key.name} />
          </>
        )}

        <label className={LABEL}>
          <span>
            Nombre
            <Required />
          </span>
          <input
            name="nombre"
            defaultValue={submittedOr(state, "nombre", name)}
            required
            maxLength={100}
            aria-invalid={nameError !== ""}
            aria-describedby="nombre-error"
            className={inputClass(nameError)}
          />
          <FieldError id="nombre-error" message={nameError} />
        </label>

        <div className="grid gap-3 sm:grid-cols-3">
          <div className={LABEL}>
            <span id="duracion-label">
              Duración estimada
              <Required />
            </span>
            <div className="grid grid-cols-2 gap-1.5" role="group" aria-labelledby="duracion-label">
              <input
                name="duracion_horas"
                inputMode="numeric"
                defaultValue={submittedOr(state, "duracion_horas", duration.hours)}
                placeholder="h"
                aria-label="Horas"
                aria-invalid={durationError !== ""}
                className={inputClass(durationError) + " num"}
              />
              <input
                name="duracion_minutos"
                inputMode="numeric"
                defaultValue={submittedOr(state, "duracion_minutos", duration.minutes)}
                placeholder="min"
                aria-label="Minutos"
                aria-invalid={durationError !== ""}
                className={inputClass(durationError) + " num"}
              />
            </div>
            <FieldError id="duracion-error" message={durationError} />
          </div>
          <label className={LABEL}>
            <span>
              Mejor horario de inicio
              <Required />
            </span>
            <input
              type="time"
              name="mejor_horario"
              required
              defaultValue={submittedOr(state, "mejor_horario", bestStart)}
              aria-invalid={startError !== ""}
              className={inputClass(startError) + " num"}
            />
            <FieldError id="mejor-horario-error" message={startError} />
          </label>
          <label className={LABEL}>
            <span>
              Dificultad
              <Required />
            </span>
            <select
              name="dificultad"
              required
              defaultValue={submittedOr(state, "dificultad", difficulty)}
              aria-invalid={difficultyError !== ""}
              className={inputClass(difficultyError)}
            >
              <option value="">Elige la dificultad</option>
              {props.difficulties.map(renderDifficulty)}
            </select>
            <FieldError id="dificultad-error" message={difficultyError} />
          </label>
        </div>

        <SequenceEditor
          name="elemento"
          label="Secuencia de hitos y paradas"
          initialItems={elements}
          options={props.elementOptions}
          searchPlaceholder="Agregar un hito o una parada"
          help="Una sola numeración para hitos y paradas. El origen y el destino deben ser hitos; la ruta toma el municipio y el estado del origen."
          error={fieldError(state, "elemento")}
        />

        <MultiPicker
          name="guia"
          label="Guías adscritos"
          initial={guides}
          options={props.guideOptions}
          placeholder="Adscribir un guía registrado…"
          help="Solo aparecen guías registrados en Actores."
          emptyText="La ruta todavía no tiene guías adscritos."
        />

        <FormResult state={state} />
      </form>

      <div className="mt-5 flex flex-wrap items-center justify-between gap-3 border-t border-line-2 pt-4">
        <div>
          {route !== null && (
            <ConfirmDelete
              itemLabel={route.key.name}
              triggerLabel="Eliminar ruta"
              description="Se elimina la ruta con su secuencia y sus guías adscritos. Si tiene recorridos, experiencias o contrataciones no se puede eliminar, para conservar su historial."
              action={props.deleteAction}
              fields={{ ruta_estado: route.key.state, ruta_municipio: route.key.municipality, ruta_nombre: route.key.name }}
            />
          )}
        </div>
        <div className="flex gap-2">
          <Link href={props.cancelHref} className={buttonClass("ghost")}>
            Descartar
          </Link>
          <button type="submit" form={FORM_ID} disabled={pending} className={buttonClass("primary")}>
            Guardar ruta
          </button>
        </div>
      </div>
    </div>
  );
}
