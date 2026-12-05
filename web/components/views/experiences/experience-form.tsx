"use client";

import { useActionState, useState, type ChangeEvent, type SyntheticEvent } from "react";
import { Drawer } from "@/components/forms/drawer";
import { buttonClass } from "@/components/ui/button";
import { Callout } from "@/components/ui/callout";
import type { Experience, ExperienceOptions } from "@/lib/experiences";
import { createExperience, editExperience } from "@/server/actions/experiences";

const control = "mt-1 block w-full rounded-lg border border-line bg-surface px-3 py-2 text-ink focus:outline-accent";
const group = "grid gap-4 sm:grid-cols-2";

function keepValues(event: SyntheticEvent<HTMLFormElement>) {
  event.preventDefault();
}

function DetailsFields({ experience }: { experience?: Experience }) {
  return <>
    <label className="block">Título<input className={control} required maxLength={100} name="title" defaultValue={experience?.titulo} /></label>
    <label className="block">Descripción<textarea className={control} required rows={3} name="description" defaultValue={experience?.descripcion} /></label>
    <div className={group}>
      <label>Activación<input className={control} type="date" required name="start" defaultValue={experience?.fecha_activacion} /></label>
      <label>Vencimiento<input className={control} type="date" required name="end" defaultValue={experience?.fecha_vencimiento} /></label>
      <label>Precio total (Bs.)<input className={control} type="number" min=".01" step=".01" required name="price" defaultValue={experience?.precio_total} /></label>
      <label>Cupo máximo<input className={control} type="number" min="1" step="1" required name="capacity" defaultValue={experience?.cupo_maximo} /></label>
      <label>Descuento (%)<input className={control} type="number" min="0" max="100" step=".01" required name="discount" defaultValue={experience?.porcentaje_descuento ?? 0} /></label>
      <label>Código promocional (opcional)<input className={control} name="code" defaultValue={experience?.codigo_promocional ?? ""} maxLength={30} /></label>
    </div>
  </>;
}

export function ExperienceEditor({ experience, listHref }: { experience: Experience; listHref: string }) {
  const update = editExperience.bind(null, experience.titulo, experience.fecha_activacion);
  const [message, action, pending] = useActionState(update, "");
  return <Drawer title="Editar experiencia" closeHref={listHref}>
    <form action={action} onReset={keepValues} className="space-y-5 p-6 text-sm">
      <input type="hidden" name="listQuery" value={listHref.split("?")[1]} />
      <DetailsFields experience={experience} />
      {message && <Callout tone="crit">{message}</Callout>}
      <button className={buttonClass("primary")} disabled={pending}>Guardar cambios</button>
    </form>
  </Drawer>;
}

export function ExperienceForm({ options, listHref }: { options: ExperienceOptions; listHref: string }) {
  const [message, action, pending] = useActionState(createExperience, "");
  const [routeKey, setRouteKey] = useState("");
  function chooseRoute(event: ChangeEvent<HTMLSelectElement>) { setRouteKey(event.target.value); }
  const route = options.routes.find(matchesRoute);
  function matchesRoute(item: ExperienceOptions["routes"][number]) { return JSON.stringify(item.key) === routeKey; }
  function renderRoute(item: ExperienceOptions["routes"][number]) {
    const key = JSON.stringify(item.key);
    return <option key={key} value={key}>{item.key[2]} · {item.key[1]}, {item.key[0]}</option>;
  }
  function renderGuide(key: string[]) {
    const value = JSON.stringify(key);
    if (options.ownGuide && JSON.stringify(options.ownGuide) !== value) return null;
    return <option key={value} value={value}>{key.join(" · ")}</option>;
  }
  function renderMerchant(item: ExperienceOptions["merchants"][number]) {
    if (options.ownMerchant && options.ownMerchant !== item.id) return null;
    return <option key={item.id} value={item.id}>{item.name}</option>;
  }
  function renderService(item: ExperienceOptions["merchants"][number]) {
    return <label key={item.id} className="flex items-center gap-2"><input type="checkbox" name="service" value={item.id} />{item.name}</label>;
  }
  function renderStop(key: string[]) {
    const value = JSON.stringify(key);
    return <label key={value} className="flex items-center gap-2"><input type="checkbox" name="stop" value={value} />{key[3]} · {key[2]}</label>;
  }
  return (
    <Drawer title="Registrar experiencia" closeHref={listHref}>
      <form action={action} onReset={keepValues} className="space-y-5 p-6 text-sm">
        <input type="hidden" name="listQuery" value={listHref.split("?")[1]} />
        <DetailsFields />
        <label className="block">Comercio promotor<select className={control} required name="merchant" defaultValue={options.ownMerchant ?? ""}>
          <option value="" disabled>Selecciona un comercio</option>{options.merchants.map(renderMerchant)}
        </select></label>
        <label className="block">Guía<select className={control} required name="guide" defaultValue={options.ownGuide && JSON.stringify(options.ownGuide) || ""}>
          <option value="" disabled>Selecciona un guía</option>{options.guides.map(renderGuide)}
        </select></label>
        <label className="block">Ruta<select name="route" className={control} required value={routeKey} onChange={chooseRoute}>
          <option value="" disabled>Selecciona una ruta</option>{options.routes.map(renderRoute)}
        </select></label>
        <fieldset className="space-y-2" key={routeKey}><legend className="mb-2 font-medium">Hitos incluidos</legend>
          {route && route.stops.map(renderStop)}{!route && <p className="text-muted">Selecciona una ruta para ver sus hitos.</p>}
        </fieldset>
        <fieldset className="space-y-2"><legend className="mb-2 font-medium">Comercios incluidos</legend>{options.merchants.map(renderService)}</fieldset>
        {message && <Callout tone="crit">{message}</Callout>}
        <button className={buttonClass("primary")} disabled={pending}>Guardar experiencia</button>
      </form>
    </Drawer>
  );
}
