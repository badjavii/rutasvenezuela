"use client";

import { useActionState, useState, type ChangeEvent } from "react";
import { Callout, type CalloutTone } from "@/components/ui/callout";
import { buttonClass } from "@/components/ui/button";
import { formatDateTime } from "@/lib/format";
import type { CheckFormState, CredentialCheck } from "@/lib/credentials";
import { processCredential } from "@/server/actions/credentials";

const feedback: Record<CredentialCheck["resultado"], { title: string; detail: string; tone: CalloutTone }> = {
  inexistente: { title: "Credencial no auténtica", detail: "No hay una reserva con ese código.", tone: "crit" },
  otro_aliado: { title: "Asignada a otro aliado", detail: "Solo el comercio o guía asignado puede canjearla.", tone: "warn" },
  ya_usada: { title: "Credencial ya usada", detail: "El canje ya fue registrado.", tone: "warn" },
  cancelada: { title: "Credencial cancelada", detail: "El visitante canceló esta reserva.", tone: "warn" },
  vencida: { title: "Credencial vencida", detail: "Pasó la hora de la visita sin que se registrara el canje.", tone: "warn" },
  fuera_horario: { title: "Fuera de horario", detail: "El horario del destino no permite este canje.", tone: "warn" },
  anticipada: { title: "Credencial válida para una visita futura", detail: "Valida el código de nuevo en el minuto de la cita para canjearlo.", tone: "info" },
  valida: { title: "Credencial válida", detail: "Puedes registrar la entrada con el botón de canje.", tone: "ok" },
  canjeada: { title: "Credencial canjeada", detail: "La entrada quedó registrada.", tone: "ok" },
};
const initial: CheckFormState = { code: "" };

export function ValidationForm() {
  const [state, action, pending] = useActionState(processCredential, initial);
  const [code, setCode] = useState("");
  function change(event: ChangeEvent<HTMLInputElement>) { setCode(event.target.value); }
  let panel = null;
  if (state.code === code.trim() && state.check) {
    const result = state.check;
    const message = feedback[result.resultado];
    panel = <section aria-label="Resultado de la validación" className="space-y-4">
      <Callout tone={message.tone} title={message.title}>{message.detail}</Callout>
      {result.estado && <dl className="flex flex-wrap gap-x-8 gap-y-2 text-sm">
        <div><dt className="text-muted">Estado</dt><dd>{result.estado}</dd></div>
        {result.fecha && <div><dt className="text-muted">Visita programada (Venezuela)</dt><dd>{formatDateTime(result.fecha)}</dd></div>}
      </dl>}
      {result.resultado === "valida" && <button className={buttonClass("primary")} name="operation" value="redeem" disabled={pending}>Canjear credencial</button>}
    </section>;
  }

  return <form action={action} className="mt-6 max-w-xl space-y-5 rounded-card border border-line bg-surface p-6">
    <label className="block text-sm font-medium">Código de verificación
      <input name="code" value={code} onChange={change} readOnly={pending} required maxLength={30} autoComplete="off" spellCheck={false}
        className="mt-1 block w-full rounded-lg border border-line bg-surface px-3 py-2 font-mono text-ink focus:outline-accent" />
    </label>
    <button className={buttonClass("ghost")} name="operation" value="validate" disabled={pending}>Validar código</button>
    {state.code === code.trim() && state.error && <Callout tone="crit">{state.error}</Callout>}
    {panel}
  </form>;
}
