"use client";

import { useActionState } from "react";
import type { ReactNode } from "react";
import { FieldError, FormResult } from "@/components/forms/form-feedback";
import { MultiPicker } from "@/components/forms/multi-picker";
import type { PickerOption } from "@/components/forms/multi-picker";
import { TextList } from "@/components/forms/text-list";
import { buttonClass } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { classNames } from "@/lib/class-names";
import { INITIAL_FORM_STATE, fieldError, submittedListOr, submittedOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";
import type { GuideKey } from "@/lib/guide-key";

// Formulario de un guía o baquiano (HU-29.1 y HU-29.3). Se identifica por su Registro
// Turístico Nacional junto con su código de licencia; el gestor rechaza la combinación
// repetida. Perfil: acreditación, trayectoria, especialidades, idiomas, tarifa y los
// municipios de su zona (al menos uno de cada lista, RR-38 a RR-40). La contraseña es de
// su cuenta (RR-37); al editar, vacía no la cambia.

export interface GuideDraft {
  key: GuideKey;
  accreditation: string;
  years: number;
  specialties: string[];
  languages: string[];
  hourlyRate: string;
  zone: PickerOption[];
}

export interface GuideFormProps {
  action: FormAction;
  guide: GuideDraft | null;
  municipalities: PickerOption[];
}

const INPUT = "h-9 w-full rounded-[9px] border bg-surface px-2.5 text-[13.5px] outline-none focus:border-accent";
const LABEL = "grid gap-1.5 text-[13px] font-medium text-ink-2";

function inputClass(error: string): string {
  return classNames(INPUT, error !== "" && "border-crit", error === "" && "border-line");
}

function Required() {
  return <span className="text-crit"> *</span>;
}

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <section className="grid gap-4 border-b border-line-2 px-6 py-5 last:border-b-0">
      <h4 className="text-[11px] font-semibold uppercase tracking-wider text-faint">{title}</h4>
      {children}
    </section>
  );
}

function pickedOr(stored: PickerOption[], submitted: string[] | null, options: PickerOption[]): PickerOption[] {
  if (submitted === null) {
    return stored;
  }
  const result: PickerOption[] = [];
  for (const value of submitted) {
    for (const option of options) {
      if (option.value === value) {
        result.push(option);
      }
    }
  }
  return result;
}

export function GuideForm({ action, guide, municipalities }: GuideFormProps) {
  const [state, formAction, pending] = useActionState(action, INITIAL_FORM_STATE);

  let rtn = "";
  let license = "";
  let accreditation = "";
  let years = "";
  let specialties: string[] = [];
  let languages: string[] = [];
  let rate = "";
  let zone: PickerOption[] = [];
  if (guide !== null) {
    rtn = guide.key.rtn;
    license = guide.key.license;
    accreditation = guide.accreditation;
    years = String(guide.years);
    specialties = guide.specialties;
    languages = guide.languages;
    rate = guide.hourlyRate;
    zone = guide.zone;
  }
  let submittedZone: string[] | null = submittedListOr(state, "municipio", []);
  if (state.values === undefined || state.values.municipio === undefined) {
    submittedZone = null;
  }

  const keyError = fieldError(state, "rtn");
  const yearsError = fieldError(state, "anios");
  const rateError = fieldError(state, "tarifa");
  const passwordError = fieldError(state, "contrasena");
  const zoneError = fieldError(state, "municipio");

  let passwordHelp = "Con su RTN, su código de licencia y esta contraseña entra a la plataforma.";
  if (guide !== null) {
    passwordHelp = "Déjala vacía para no cambiarla.";
  }

  return (
    <form action={formAction} className="flex h-full flex-col">
      {guide !== null && (
        <>
          <input type="hidden" name="guia_rtn" value={guide.key.rtn} />
          <input type="hidden" name="guia_licencia" value={guide.key.license} />
        </>
      )}
      <Section title="Identificación">
        <div className="grid gap-4 sm:grid-cols-2">
          <label className={LABEL}>
            <span>
              Registro Turístico Nacional
              <Required />
            </span>
            <input
              name="rtn"
              required
              maxLength={30}
              defaultValue={submittedOr(state, "rtn", rtn)}
              aria-invalid={keyError !== ""}
              aria-describedby="rtn-error"
              className={classNames(inputClass(keyError), "num")}
            />
          </label>
          <label className={LABEL}>
            <span>
              Código de licencia
              <Required />
            </span>
            <input
              name="licencia"
              required
              maxLength={30}
              defaultValue={submittedOr(state, "licencia", license)}
              aria-invalid={keyError !== ""}
              aria-describedby="rtn-error"
              className={classNames(inputClass(keyError), "num")}
            />
          </label>
        </div>
        <FieldError id="rtn-error" message={keyError} />
      </Section>
      <Section title="Perfil">
        <div className="grid gap-4 sm:grid-cols-[minmax(0,1fr)_9rem]">
          <label className={LABEL}>
            <span>
              Acreditación oficial
              <Required />
            </span>
            <input name="acreditacion" required maxLength={100} defaultValue={submittedOr(state, "acreditacion", accreditation)} className={inputClass("")} />
          </label>
          <label className={LABEL}>
            <span>
              Años de trayectoria
              <Required />
            </span>
            <input
              name="anios"
              type="number"
              required
              min={0}
              step={1}
              defaultValue={submittedOr(state, "anios", years)}
              aria-invalid={yearsError !== ""}
              aria-describedby="anios-error"
              className={classNames(inputClass(yearsError), "num")}
            />
            <FieldError id="anios-error" message={yearsError} />
          </label>
        </div>
        <TextList
          name="especialidad"
          label="Especialidades temáticas"
          initial={submittedListOr(state, "especialidad", specialties)}
          maxLength={100}
          placeholder="Escribe una especialidad"
          required
          error={fieldError(state, "especialidad")}
        />
        <TextList
          name="idioma"
          label="Idiomas"
          initial={submittedListOr(state, "idioma", languages)}
          maxLength={100}
          placeholder="Escribe un idioma"
          required
          error={fieldError(state, "idioma")}
        />
        <label className={classNames(LABEL, "sm:max-w-[12rem]")}>
          <span>
            Tarifa por hora (Bs.)
            <Required />
          </span>
          <input
            name="tarifa"
            required
            inputMode="decimal"
            placeholder="320,00"
            defaultValue={submittedOr(state, "tarifa", rate)}
            aria-invalid={rateError !== ""}
            aria-describedby="tarifa-error"
            className={classNames(inputClass(rateError), "num")}
          />
          <FieldError id="tarifa-error" message={rateError} />
        </label>
        <div className="grid gap-1.5">
          <MultiPicker
            name="municipio"
            label="Zona geográfica asignada"
            initial={pickedOr(zone, submittedZone, municipalities)}
            options={municipalities}
            placeholder="Agregar un municipio"
            help="Uno o varios municipios. Solo puede adscribirse a rutas fijas de su zona."
            emptyText="Todavía no tiene municipios asignados."
            field={{ required: true }}
          />
          <FieldError id="municipio-error" message={zoneError} />
        </div>
      </Section>
      <Section title="Acceso">
        <label className={LABEL}>
          <span>
            Contraseña
            {guide === null && <Required />}
          </span>
          <input
            name="contrasena"
            type="password"
            required={guide === null}
            autoComplete="new-password"
            aria-invalid={passwordError !== ""}
            aria-describedby="contrasena-ayuda contrasena-error"
            className={inputClass(passwordError)}
          />
          <span id="contrasena-ayuda" className="text-xs font-normal text-muted">
            {passwordHelp}
          </span>
          <FieldError id="contrasena-error" message={passwordError} />
        </label>
        <p className="flex items-start gap-2 rounded-[10px] bg-paper px-3 py-2.5 text-[12.5px] text-muted">
          <Icon name="users" size={15} />
          Un guía puede ser también visitante: se registra aparte, con su cédula.
        </p>
      </Section>
      <div className="px-6">
        <FormResult state={state} />
      </div>
      <div className="mt-auto flex justify-end gap-2 border-t border-line px-6 py-4">
        <button type="submit" disabled={pending} className={buttonClass("primary")}>
          Guardar guía
        </button>
      </div>
    </form>
  );
}
