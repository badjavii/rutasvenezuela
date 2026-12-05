"use client";

import Link from "next/link";
import { useActionState, useState, type ChangeEvent, type SyntheticEvent } from "react";
import { Drawer } from "@/components/forms/drawer";
import { buttonClass } from "@/components/ui/button";
import { Callout } from "@/components/ui/callout";
import { formatDate } from "@/lib/format";
import type { CredentialOptions } from "@/lib/credentials";
import { reserve, cancel } from "@/server/actions/credentials";

const control = "mt-1 block w-full rounded-lg border border-line bg-surface px-3 py-2 text-ink focus:outline-accent";

function preserveInputs(event: SyntheticEvent<HTMLFormElement>) { event.preventDefault(); }

export function ReservationForm({ options }: { options: CredentialOptions }) {
  const [message, action, pending] = useActionState(reserve, "");
  const [selected, setSelected] = useState("");
  let reservedMerchant: string | null = null;
  for (const destination of options.destinations) {
    if (destination.key.length === 1 && JSON.stringify(destination.key) === selected) reservedMerchant = destination.key[0];
  }
  function choose(event: ChangeEvent<HTMLSelectElement>) { setSelected(event.target.value); }
  function destinationOption(destination: CredentialOptions["destinations"][number]) {
    const key = JSON.stringify(destination.key);
    return <option key={key} value={key}>{destination.label}</option>;
  }
  function validatorOption(validator: CredentialOptions["validators"][number]) {
    if (validator.rif && reservedMerchant && validator.rif !== reservedMerchant) return null;
    return <option key={validator.id} value={validator.id}>{validator.label}</option>;
  }
  function promotionOption(promotion: [string, string]) {
    const key = JSON.stringify(promotion);
    return <option key={key} value={key}>{promotion[0]} · {formatDate(promotion[1])}</option>;
  }
  return <Drawer title="Adquirir credencial" closeHref="/mis-credenciales">
    <form action={action} onReset={preserveInputs} className="space-y-5 p-6 text-sm">
      <label className="block">Hito o comercio<select name="destination" className={control} value={selected} onChange={choose} required>
        <option value="" disabled>Selecciona el destino</option>{options.destinations.map(destinationOption)}
      </select></label>
      <label className="block">Quién validará la entrada<select name="validator" key={selected} className={control} defaultValue="" required>
        <option value="" disabled>Selecciona un guía o comercio</option>{options.validators.map(validatorOption)}
      </select></label>
      <label className="block">Fecha y hora de la visita (Venezuela)
        <input name="scheduled" className={control} type="datetime-local" step="3600" aria-describedby="reservation-hour" required />
        <span id="reservation-hour" className="mt-1 block text-sm text-muted">Elige una hora en punto, como las 10:00 o las 11:00.</span>
      </label>
      <div className="grid gap-4 sm:grid-cols-2">
        <label>Monto abonado (Bs.)<input name="amount" className={control} type="number" min="0" step=".01" required /></label>
        <label>Beneficiarios<input name="people" className={control} type="number" min="1" defaultValue="1" required /></label>
      </div>
      <label className="block">Experiencia promocional<select name="promotion" className={control} defaultValue="">
        <option value="">Sin promoción</option>{options.promotions.map(promotionOption)}
      </select></label>
      {message && <Callout tone="crit">{message}</Callout>}
      <button disabled={pending} className={buttonClass("primary")}>Adquirir credencial</button>
    </form>
  </Drawer>;
}

export function CancellationForm({ code, destination }: { code: string; destination: string }) {
  const [message, action, pending] = useActionState(cancel.bind(null, code), "");
  return <Drawer title="Cancelar credencial" closeHref="/mis-credenciales">
    <form action={action} className="space-y-5 p-6 text-sm">
      <p>¿Quieres cancelar tu reserva para <strong>{destination}</strong>? La credencial dejará de servir para entrar.</p>
      <p className="break-all font-mono">{code}</p>
      {message && <Callout tone="crit">{message}</Callout>}
      <div className="flex flex-wrap gap-2">
        <Link className={buttonClass("ghost")} href="/mis-credenciales">Conservar reserva</Link>
        <button className={buttonClass("danger")} disabled={pending}>Confirmar cancelación</button>
      </div>
    </form>
  </Drawer>;
}
