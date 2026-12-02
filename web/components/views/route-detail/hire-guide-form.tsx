"use client";

import { useActionState } from "react";
import { FieldError, FormResult } from "@/components/forms/form-feedback";
import { buttonClass } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { classNames } from "@/lib/class-names";
import { INITIAL_FORM_STATE, fieldError, submittedOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";

// Contratar un guía (VA-3, criterios 2 y 3). Solo ofrece los guías adscritos a la ruta;
// el visitante sale de la sesión y el número de contratación lo genera el gestor, que
// también comprueba la adscripción (RR-118).

export interface HireOption {
  value: string;
  label: string;
}

const INPUT = "h-9 w-full rounded-[9px] border bg-surface px-2.5 text-[13.5px] text-ink outline-none focus:border-accent";

export function HireGuideForm({ action, options, selected }: { action: FormAction; options: HireOption[]; selected: string }) {
  const [state, formAction, pending] = useActionState(action, INITIAL_FORM_STATE);

  function renderOption(option: HireOption) {
    return (
      <option key={option.value} value={option.value}>
        {option.label}
      </option>
    );
  }

  const guideError = fieldError(state, "guia");
  const dateError = fieldError(state, "fecha");

  return (
    <form id="contratar" action={formAction} className="grid gap-3 rounded-[12px] border border-line bg-surface px-5 py-4">
      <h3 className="text-[14.5px] font-semibold">Contratar guía</h3>
      <div className="grid gap-3 sm:grid-cols-2">
        <label className="grid gap-1.5 text-[13px] font-medium text-ink-2">
          <span>
            Guía adscrito<span className="text-crit"> *</span>
          </span>
          <select
            name="guia"
            required
            defaultValue={submittedOr(state, "guia", selected)}
            aria-invalid={guideError !== ""}
            aria-describedby="guia-error"
            className={classNames(INPUT, guideError !== "" && "border-crit", guideError === "" && "border-line")}
          >
            <option value="">Elige un guía</option>
            {options.map(renderOption)}
          </select>
          <FieldError id="guia-error" message={guideError} />
        </label>
        <label className="grid gap-1.5 text-[13px] font-medium text-ink-2">
          <span>
            Fecha del recorrido<span className="text-crit"> *</span>
          </span>
          <input
            type="date"
            name="fecha"
            required
            defaultValue={submittedOr(state, "fecha", "")}
            aria-invalid={dateError !== ""}
            aria-describedby="fecha-error"
            className={classNames(INPUT, "num", dateError !== "" && "border-crit", dateError === "" && "border-line")}
          />
          <FieldError id="fecha-error" message={dateError} />
        </label>
      </div>
      <button type="submit" disabled={pending} className={buttonClass("primary")}>
        <Icon name="check" size={16} />
        Confirmar contratación
      </button>
      <FormResult state={state} />
      <p className="flex items-start gap-2 text-[12.5px] text-muted">
        <Icon name="lock" size={14} />
        Solo se contratan guías adscritos a esta ruta. Otros guías registrados no aparecen.
      </p>
    </form>
  );
}
