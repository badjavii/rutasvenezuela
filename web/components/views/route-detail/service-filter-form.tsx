"use client";

import { useRef, useState } from "react";
import type { FormEvent } from "react";
import { MODE_SPEEDS, SERVICE_TYPOLOGIES, sentenceCase } from "@/lib/catalog-values";
import type { ServiceFilters } from "@/server/routes/service-filters";

// Filtros de Servicios (HU-04). Van en la URL (GET) y se aplican al cambiar. «Mi
// posición actual» pide la ubicación al navegador solo cuando el visitante la elige;
// la latitud y la longitud viajan en la URL para que el gestor calcule la distancia en
// línea recta (criterio 4).

interface Choice {
  value: string;
  label: string;
}

const ORIGINS: Choice[] = [
  { value: "inicio", label: "Inicio de la ruta" },
  { value: "posicion", label: "Mi posición actual" },
];

const SEGMENT_OPTION =
  "cursor-pointer whitespace-nowrap rounded-[7px] px-3 py-1.5 text-[13px] font-medium text-muted hover:text-ink has-[:checked]:bg-surface has-[:checked]:text-ink has-[:checked]:shadow-sm has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-accent";

function Segmented({ legend, name, options, current }: { legend: string; name: string; options: Choice[]; current: string }) {
  function renderOption(option: Choice) {
    return (
      <label key={option.value} className={SEGMENT_OPTION}>
        <input type="radio" name={name} value={option.value} defaultChecked={option.value === current} className="sr-only" />
        {option.label}
      </label>
    );
  }
  return (
    <fieldset>
      <legend className="mb-1.5 text-[12px] font-medium text-muted">{legend}</legend>
      <div className="flex flex-wrap gap-1 rounded-[9px] bg-track p-1">{options.map(renderOption)}</div>
    </fieldset>
  );
}

function typologyChoice(value: string): Choice {
  return { value: value, label: sentenceCase(value) };
}

export function ServiceFilterForm({ action, filters }: { action: string; filters: ServiceFilters }) {
  const formRef = useRef<HTMLFormElement>(null);
  const latitudeRef = useRef<HTMLInputElement>(null);
  const longitudeRef = useRef<HTMLInputElement>(null);
  const [locating, setLocating] = useState(false);
  const [message, setMessage] = useState("");

  let latitude = "";
  let longitude = "";
  if (filters.position !== null) {
    latitude = String(filters.position.latitude);
    longitude = String(filters.position.longitude);
  }

  function setCoordinates(lat: string, lon: string, enabled: boolean): void {
    if (latitudeRef.current !== null && longitudeRef.current !== null) {
      latitudeRef.current.value = lat;
      longitudeRef.current.value = lon;
      latitudeRef.current.disabled = !enabled;
      longitudeRef.current.disabled = !enabled;
    }
  }

  function located(position: GeolocationPosition): void {
    setLocating(false);
    setCoordinates(position.coords.latitude.toFixed(6), position.coords.longitude.toFixed(6), true);
    if (formRef.current !== null) {
      formRef.current.requestSubmit();
    }
  }

  function notLocated(): void {
    setLocating(false);
    setMessage("No se pudo leer tu posición. Permite el acceso a la ubicación en el navegador o calcula desde el inicio de la ruta.");
  }

  // Antes de enviar: sin «Mi posición actual» las coordenadas no viajan; con ella y sin
  // coordenadas, primero se piden al navegador.
  function handleSubmit(event: FormEvent<HTMLFormElement>): void {
    const origin = new FormData(event.currentTarget).get("desde");
    if (origin !== "posicion") {
      setCoordinates("", "", false);
      return;
    }
    if (latitudeRef.current !== null && latitudeRef.current.value !== "") {
      setCoordinates(latitudeRef.current.value, longitudeRef.current?.value ?? "", true);
      return;
    }
    event.preventDefault();
    if (!("geolocation" in navigator)) {
      notLocated();
      return;
    }
    setMessage("");
    setLocating(true);
    navigator.geolocation.getCurrentPosition(located, notLocated, { enableHighAccuracy: true, timeout: 10000 });
  }

  // Elegir de nuevo «Mi posición actual» vuelve a leer la posición.
  function handleChange(event: FormEvent<HTMLFormElement>): void {
    const target = event.target;
    if (target instanceof HTMLInputElement && target.name === "desde" && target.value === "posicion") {
      setCoordinates("", "", true);
    }
    event.currentTarget.requestSubmit();
  }

  function renderMode(mode: string) {
    return (
      <option key={mode} value={mode}>
        {sentenceCase(mode)} · {MODE_SPEEDS[mode]} km/h
      </option>
    );
  }

  return (
    <form ref={formRef} action={action} onSubmit={handleSubmit} onChange={handleChange} className="grid gap-3">
      <div className="flex flex-wrap items-end gap-x-6 gap-y-4">
        <Segmented legend="Tipología de servicio" name="tipologia" options={SERVICE_TYPOLOGIES.map(typologyChoice)} current={filters.typology} />
        <Segmented legend="Calcular tiempo desde" name="desde" options={ORIGINS} current={filters.origin} />
        <label className="grid gap-1.5 text-[12px] font-medium text-muted">
          Modo de transporte
          <select
            name="modo"
            defaultValue={filters.mode}
            className="h-9 w-56 max-w-full rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px] text-ink outline-none focus:border-accent"
          >
            {Object.keys(MODE_SPEEDS).map(renderMode)}
          </select>
        </label>
      </div>
      <input ref={latitudeRef} type="hidden" name="lat" defaultValue={latitude} disabled={filters.origin !== "posicion"} />
      <input ref={longitudeRef} type="hidden" name="lon" defaultValue={longitude} disabled={filters.origin !== "posicion"} />
      {locating && (
        <p role="status" className="text-[13px] text-muted">
          Leyendo tu posición…
        </p>
      )}
      {message !== "" && (
        <p role="alert" className="text-[13px] text-crit">
          {message}
        </p>
      )}
    </form>
  );
}
