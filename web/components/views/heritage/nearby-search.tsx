"use client";
/**
 * @file nearby-search.tsx
 * @author Javier Otero
 * @brief Formulario V05 para enviar una posición voluntariamente al gestor.
 * @note No se convierte la altitud GPS elipsoidal en elevación del modelo.
 */
import {useActionState,useState} from "react";
import {ArViewer} from "./ar-viewer";
import {Callout} from "@/components/ui/callout";
import {buttonClass} from "@/components/ui/button";
import {INITIAL_NEARBY} from "@/lib/nearby-state";
import type {NearbyState} from "@/lib/nearby-state";
const INPUT="h-9 rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px]";

/** @brief Permite confirmar las coordenadas antes de solicitar la consulta protegida. */
export function NearbySearch({action}:{action:(state:NearbyState,data:FormData)=>Promise<NearbyState>}) {
  const [state,submit,pending]=useActionState(action,INITIAL_NEARBY);
  const [latitude,setLatitude]=useState("");
  const [longitude,setLongitude]=useState("");
  const [locationError,setLocationError]=useState("");
  function changeLatitude(event:React.ChangeEvent<HTMLInputElement>):void{setLatitude(event.target.value);}
  function changeLongitude(event:React.ChangeEvent<HTMLInputElement>):void{setLongitude(event.target.value);}
  function readLocation():void {
    if(!navigator.geolocation){setLocationError("Geolocalización no disponible.");return;}
    function success(position:GeolocationPosition):void{
      setLatitude(String(position.coords.latitude));setLongitude(String(position.coords.longitude));setLocationError("");
    }
    function failure():void{setLocationError("No se obtuvo la ubicación. Puedes introducir las coordenadas manualmente.");}
    navigator.geolocation.getCurrentPosition(success,failure,{enableHighAccuracy:true,timeout:10000,maximumAge:0});
  }
  return <div className="grid gap-4">
    <Callout tone="info">El radio se calcula horizontalmente de forma provisional. Introduce la elevación de referencia del modelo; no se sustituye automáticamente por la altitud GPS. La posición se envía solo al buscar.</Callout>
    <form action={submit} className="grid gap-3 rounded-[12px] border border-line bg-surface p-4">
      <div className="grid gap-3 sm:grid-cols-3">
        <label className="grid gap-1 text-sm">Latitud<input required type="number" step="any" name="latitude" value={latitude} onChange={changeLatitude} min="-90" max="90" className={INPUT}/></label>
        <label className="grid gap-1 text-sm">Longitud<input required type="number" step="any" name="longitude" value={longitude} onChange={changeLongitude} min="-180" max="180" className={INPUT}/></label>
        <label className="grid gap-1 text-sm">Elevación (m)<input required type="number" step="any" name="elevation" className={INPUT}/></label>
      </div>
      {locationError && <Callout tone="warn">{locationError}</Callout>}
      <div className="flex flex-wrap gap-2">
        <button type="button" onClick={readLocation} className={buttonClass("ghost")}>Leer GPS local</button>
        <button type="submit" disabled={pending} className={buttonClass("primary")}>Buscar recursos cercanos</button>
      </div>
    </form>
    {state.status==="error" && <Callout tone="crit">{state.message}</Callout>}
    {state.status==="ok" && <ArViewer live key={state.revision} anchors={state.anchors}/>}
  </div>;
}
