"use client";

import { useActionState } from "react";
import Link from "next/link";
import { FieldError, FormResult } from "@/components/forms/form-feedback";
import { SequenceEditor } from "@/components/forms/sequence-editor";
import type { SequenceItem } from "@/components/forms/sequence-editor";
import { buttonClass } from "@/components/ui/button";
import { classNames } from "@/lib/class-names";
import { splitDuration } from "@/lib/duration";
import { INITIAL_FORM_STATE, fieldError, submittedOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";
import type { RouteKey } from "@/lib/route-links";

// Editor de una ruta dinámica (HU-25.1 y HU-25.3): nombre, hitos en orden de visita,
// preferencia de transporte, visibilidad y detalles opcionales. Registrar y modificar
// usan el mismo editor; al modificar viaja la clave original de la ruta. Las reglas
// (al menos origen y destino, nombre único en su municipio de origen) las aplica el
// gestor y sus mensajes vuelven a cada campo.

export type TransportPreference = "a pie" | "bicicleta" | "transporte público" | "vehículo adaptado";
export type Visibility = "privada" | "pública";

export interface DynamicRouteDraft {
  key: RouteKey;
  landmarks: SequenceItem[];
  transport: TransportPreference;
  visibility: Visibility;
  durationMinutes: number | null;
  bestStart: string | null;
  difficulty: string | null;
}

export interface RouteEditorProps {
  action: FormAction;
  route: DynamicRouteDraft | null;
  landmarkOptions: SequenceItem[];
  difficulties: string[];
  cancelHref: string;
}

// ck_ruta_dinamica_preferencia y ck_ruta_dinamica_visibilidad (RR-106).
const TRANSPORTS: { value: TransportPreference; label: string }[] = [
  { value: "a pie", label: "A pie" },
  { value: "bicicleta", label: "Bicicleta" },
  { value: "transporte público", label: "Transporte público" },
  { value: "vehículo adaptado", label: "Vehículo adaptado" },
];

const VISIBILITIES: { value: Visibility; label: string; help: string }[] = [
  { value: "privada", label: "Privada", help: "Solo la ves tú." },
  { value: "pública", label: "Pública", help: "Aparece en Explorar para otros visitantes." },
];

const INPUT = "h-9 w-full rounded-[9px] border bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent";
const LABEL = "grid gap-1.5 text-[13px] font-medium text-ink-2";

function inputClass(error: string): string {
  return classNames(INPUT, error !== "" && "border-crit", error === "" && "border-line");
}

export function RouteEditor({ action, route, landmarkOptions, difficulties, cancelHref }: RouteEditorProps) {
  const [state, formAction, pending] = useActionState(action, INITIAL_FORM_STATE);

  let name = "";
  let landmarks: SequenceItem[] = [];
  let transport: TransportPreference = "a pie";
  let visibility: Visibility = "privada";
  let bestStart = "";
  let difficulty = "";
  let durationMinutes: number | null = null;
  if (route !== null) {
    durationMinutes = route.durationMinutes;
    name = route.key.name;
    landmarks = route.landmarks;
    transport = route.transport;
    visibility = route.visibility;
    if (route.bestStart !== null) {
      bestStart = route.bestStart;
    }
    if (route.difficulty !== null) {
      difficulty = route.difficulty;
    }
  }

  const duration = splitDuration(durationMinutes);
  const nameError = fieldError(state, "nombre");
  const durationError = fieldError(state, "duracion");

  function renderTransport(option: { value: TransportPreference; label: string }) {
    return (
      <label
        key={option.value}
        className="cursor-pointer rounded-[7px] px-3 py-1.5 text-[13px] font-medium text-muted has-[:checked]:bg-surface has-[:checked]:text-ink has-[:checked]:shadow-[0_1px_2px_rgba(0,0,0,.08)]"
      >
        <input type="radio" name="preferencia" value={option.value} defaultChecked={option.value === submittedOr(state, "preferencia", transport)} className="sr-only" />
        {option.label}
      </label>
    );
  }

  function renderVisibility(option: { value: Visibility; label: string; help: string }) {
    return (
      <label
        key={option.value}
        className="flex cursor-pointer items-start gap-2.5 rounded-[10px] border border-line p-3 text-[13.5px] has-[:checked]:border-accent-line has-[:checked]:bg-accent-soft"
      >
        <input type="radio" name="visibilidad" value={option.value} defaultChecked={option.value === submittedOr(state, "visibilidad", visibility)} className="mt-0.5 accent-accent" />
        <span>
          {option.label}
          <span className="block text-xs text-muted">{option.help}</span>
        </span>
      </label>
    );
  }

  function renderDifficulty(value: string) {
    return (
      <option key={value} value={value}>
        {value}
      </option>
    );
  }

  let title = "Nueva ruta";
  if (route !== null) {
    title = "Editar «" + route.key.name + "»";
  }

  return (
    <form action={formAction} className="rounded-[14px] border border-line bg-surface p-5">
      <h3 className="text-[15px] font-semibold">{title}</h3>
      {route !== null && (
        <>
          <input type="hidden" name="ruta_estado" value={route.key.state} />
          <input type="hidden" name="ruta_municipio" value={route.key.municipality} />
          <input type="hidden" name="ruta_nombre" value={route.key.name} />
        </>
      )}

      <div className="mt-4 grid gap-5">
        <label className={LABEL}>
          <span>
            Nombre de la ruta<span className="text-crit"> *</span>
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

        <SequenceEditor
          name="hito"
          label="Hitos en orden de visita"
          initialItems={landmarks}
          options={landmarkOptions}
          searchPlaceholder="Buscar un hito para agregarlo"
          help="El primero es el origen y el último el destino. La ruta toma el municipio y el estado del origen."
          error={fieldError(state, "hito")}
        />

        <fieldset className="grid gap-1.5">
          <legend className="mb-1.5 text-[13px] font-medium text-ink-2">Preferencia de transporte</legend>
          <div className="inline-flex flex-wrap gap-0.5 justify-self-start rounded-[9px] bg-track p-[3px]">{TRANSPORTS.map(renderTransport)}</div>
        </fieldset>

        <fieldset className="grid gap-1.5">
          <legend className="mb-1.5 text-[13px] font-medium text-ink-2">Visibilidad</legend>
          <div className="grid gap-2 sm:grid-cols-2">{VISIBILITIES.map(renderVisibility)}</div>
        </fieldset>

        <fieldset className="grid gap-3 border-t border-line-2 pt-4">
          <legend className="pt-4 text-[11px] font-semibold uppercase tracking-wider text-faint">Detalles opcionales</legend>
          <div className="grid gap-3 sm:grid-cols-3">
            <div className={LABEL}>
              <span id="duracion-label">Duración estimada</span>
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
              Mejor horario de inicio
              <input type="time" name="mejor_horario" defaultValue={submittedOr(state, "mejor_horario", bestStart)} className={inputClass("") + " num"} />
            </label>
            <label className={LABEL}>
              Dificultad
              <select name="dificultad" defaultValue={submittedOr(state, "dificultad", difficulty)} className={inputClass("")}>
                <option value="">Sin indicar</option>
                {difficulties.map(renderDifficulty)}
              </select>
            </label>
          </div>
        </fieldset>
      </div>

      <div className="mt-5">
        <FormResult state={state} />
      </div>
      <div className="mt-5 flex justify-end gap-2 border-t border-line-2 pt-4">
        <Link href={cancelHref} className={buttonClass("ghost")}>
          Descartar
        </Link>
        <button type="submit" disabled={pending} className={buttonClass("primary")}>
          Guardar ruta
        </button>
      </div>
    </form>
  );
}
