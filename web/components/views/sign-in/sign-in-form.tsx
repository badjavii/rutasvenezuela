"use client";
/**
 * @file sign-in-form.tsx
 * @author Sebastián Armas
 * @brief Formulario de V01: tipo de identificador, identificador y contraseña (HU-08).
 * @note El tipo solo dice dónde buscar el identificador; el rol lo decide el gestor.
 */
import { useActionState, useState, type ChangeEvent } from "react";
import { Callout } from "@/components/ui/callout";
import { buttonClass } from "@/components/ui/button";
import { IDENTIFIER_TYPES, INITIAL_SIGN_IN, identifierType } from "@/lib/sign-in";
import type { IdentifierType, SignInState } from "@/lib/sign-in";

const INPUT = "h-10 w-full rounded-[9px] border border-line bg-surface px-3 text-[14px] outline-none focus:border-accent";
const LABEL = "grid gap-1.5 text-[13px] font-medium text-ink-2";

type SignInAction = (state: SignInState, data: FormData) => Promise<SignInState>;

export function SignInForm({ action }: { action: SignInAction }) {
  const [state, formAction, pending] = useActionState(action, INITIAL_SIGN_IN);
  const [type, setType] = useState(state.type);
  const [license, setLicense] = useState("");
  const chosen = identifierType(type) ?? IDENTIFIER_TYPES[0];

  function changeLicense(event: ChangeEvent<HTMLInputElement>): void {
    setLicense(event.target.value);
  }

  function renderType(option: IdentifierType) {
    let className = "flex cursor-pointer items-start gap-2 rounded-[9px] border px-2.5 py-2 text-[12.5px] leading-snug";
    if (option.value === chosen.value) {
      className += " border-accent bg-accent-soft";
    } else {
      className += " border-line hover:border-[#cfcbc2]";
    }
    function choose(): void {
      setType(option.value);
      if (option.value !== "guia") setLicense("");
    }
    return (
      <label key={option.value} className={className}>
        <input type="radio" name="tipo" value={option.value} checked={option.value === chosen.value} onChange={choose} className="mt-0.5 accent-[#1d5c4a]" />
        <span>
          {option.label}
          <small className="block text-[11.5px] text-muted">{option.actor}</small>
        </span>
      </label>
    );
  }

  let buttonLabel = "Entrar";
  if (pending) {
    buttonLabel = "Entrando…";
  }

  return (
    <form action={formAction} className="flex w-full max-w-[400px] flex-col gap-[18px]">
      <div>
        <h1 className="text-[22px] font-semibold tracking-tight">Entrar</h1>
        <p className="mt-1 text-[13.5px] text-muted">Usa el identificador con el que te registraron.</p>
      </div>
      <fieldset className="grid gap-1.5">
        <legend className="mb-1.5 text-[13px] font-medium text-ink-2">Tipo de identificador</legend>
        <div className="grid grid-cols-2 gap-1.5">{IDENTIFIER_TYPES.map(renderType)}</div>
      </fieldset>
      <label className={LABEL}>
        {chosen.label}
        <input name="identificador" required maxLength={30} autoComplete="username" defaultValue={state.identifier} className={INPUT + " tabular-nums"} />
      </label>
      {chosen.value === "guia" && (
        <label className={LABEL}>
          Código de licencia
          <input name="licencia" required maxLength={30} value={license} onChange={changeLicense} className={INPUT + " tabular-nums"} />
        </label>
      )}
      <label className={LABEL}>
        Contraseña
        <input name="contrasena" type="password" required maxLength={200} autoComplete="current-password" className={INPUT} />
      </label>
      {state.error !== null && <Callout tone="crit">{state.error}</Callout>}
      <button type="submit" disabled={pending} className={buttonClass("primary") + " h-[42px]"}>
        {buttonLabel}
      </button>
    </form>
  );
}
