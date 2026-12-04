"use client";
/**
 * @file ar-viewer.tsx
 * @author Javier Otero
 * @brief Visor móvil de prueba con cámara voluntaria y malla glTF local.
 * @note No implementa registro espacial en el mundo ni seguimiento del dispositivo.
 */
import { useEffect, useRef, useState } from "react";
import { buttonClass } from "@/components/ui/button";
import { Callout } from "@/components/ui/callout";
import { decodeDemoMesh, projectDemoMesh, safeInformationLink } from "@/lib/ar-model";
import type { Mesh, Pose, ProjectedFace } from "@/lib/ar-model";

export interface ArAnchor {
  key: string;
  name: string;
  distance: number;
  altitude: number;
  radius: number;
  pose: Pose;
  resource: { path: string; format: string; description: string };
  links: string[];
}

/**
 * @brief Representa un resultado de proximidad ya obtenido por la capa de aplicación.
 * @param anchors - Anclajes devueltos por el gestor, o fixtures explícitos en la muestra.
 * @security Solo se carga el recurso glTF local aprobado para esta demostración.
 */
export function ArViewer({anchors}: {anchors: ArAnchor[]}) {
  const video = useRef<HTMLVideoElement>(null);
  const stream = useRef<MediaStream | null>(null);
  const mounted = useRef(false);
  const cameraRequest = useRef(0);
  const [camera, setCamera] = useState(false);
  const [cameraError, setCameraError] = useState("");
  const [position, setPosition] = useState("");
  const [positionError, setPositionError] = useState("");
  const [selected, setSelected] = useState(0);
  const [orbit, setOrbit] = useState(0);
  const [mesh, setMesh] = useState<Mesh | null>(null);
  const [modelError, setModelError] = useState("");
  const anchor = anchors[selected];

  function disposeCamera(): void {
    cameraRequest.current++;
    if (stream.current !== null) {
      for (const track of stream.current.getTracks()) track.stop();
      stream.current = null;
    }
  }
  function lifecycle(): () => void {
    mounted.current = true;
    function cleanup(): void {
      mounted.current = false;
      disposeCamera();
    }
    return cleanup;
  }
  useEffect(lifecycle, []);

  function loadModel(): () => void {
    const controller = new AbortController();
    async function load(): Promise<void> {
      if (!anchor) return;
      if (anchor.resource.path !== "/models/demo.gltf" || anchor.resource.format.toLowerCase() !== "gltf") {
        setMesh(null);
        setModelError("Este formato o recurso aún no es compatible con el visor de muestra.");
        return;
      }
      try {
        const response = await fetch(anchor.resource.path, {signal:controller.signal});
        if (!response.ok) throw new Error("No se pudo cargar el recurso.");
        const document: unknown = await response.json();
        if (controller.signal.aborted) return;
        setMesh(decodeDemoMesh(document));
        setModelError("");
      } catch {
        if (!controller.signal.aborted) {
          setMesh(null);
          setModelError("No se pudo interpretar el recurso 3D.");
        }
      }
    }
    void load();
    function cleanup(): void { controller.abort(); }
    return cleanup;
  }
  useEffect(loadModel, [anchor]);

  /** @brief Solicita la cámara tras una interacción explícita del visitante. */
  async function startCamera(): Promise<void> {
    if (!navigator.mediaDevices?.getUserMedia) {
      setCameraError("La cámara requiere HTTPS o localhost y un navegador compatible.");
      return;
    }
    disposeCamera();
    const request = cameraRequest.current;
    try {
      const media = await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:"environment"}},audio:false});
      if (!mounted.current || request !== cameraRequest.current) {
        for (const track of media.getTracks()) track.stop();
        return;
      }
      stream.current = media;
      if (video.current !== null) {
        video.current.srcObject = media;
        await video.current.play();
      }
      if (mounted.current && request === cameraRequest.current) {
        setCamera(true);
        setCameraError("");
      }
    } catch {
      if (mounted.current && request === cameraRequest.current) {
        disposeCamera();
        setCamera(false);
        setCameraError("No se pudo abrir la cámara. Revisa sus permisos o usa el visor sin cámara.");
      }
    }
  }
  function stopCamera(): void {
    disposeCamera();
    if (video.current !== null) video.current.srcObject = null;
    setCamera(false);
  }

  /** @brief Lee la posición localmente; la muestra no la envía al servidor. */
  function readPosition(): void {
    if (!navigator.geolocation) {
      setPositionError("Geolocalización no disponible.");
      return;
    }
    function success(value: GeolocationPosition): void {
      if (!mounted.current) return;
      const coords = value.coords;
      let altitude = "no disponible";
      if (coords.altitude !== null) altitude = coords.altitude.toFixed(1) + " m";
      setPosition(coords.latitude.toFixed(6) + ", " + coords.longitude.toFixed(6)
        + " · altitud GPS (elipsoidal): " + altitude);
      setPositionError("");
    }
    function failure(): void {
      if (mounted.current) setPositionError("No se pudo obtener la ubicación. Revisa los permisos.");
    }
    navigator.geolocation.getCurrentPosition(success,failure,{enableHighAccuracy:true,timeout:10000,maximumAge:0});
  }
  function changeOrbit(event: React.ChangeEvent<HTMLInputElement>): void {
    setOrbit(Number(event.target.value));
  }
  function changeAnchor(event: React.ChangeEvent<HTMLSelectElement>): void {
    setSelected(Number(event.target.value));
    setOrbit(0);
  }
  function option(item: ArAnchor, index: number) {
    return <option key={item.key} value={index}>{item.name} · {item.distance.toFixed(1)} m</option>;
  }
  function face(item: ProjectedFace, index: number) {
    return <polygon key={index} points={item.points} fill={item.color} stroke="#12483a" strokeWidth="0.7"/>;
  }
  function link(item: string) {
    const href = safeInformationLink(item);
    if (href === null) return null;
    return <li key={item}><a className="break-all text-accent hover:underline" href={href} target="_blank" rel="noopener noreferrer">{href}</a></li>;
  }
  let faces: ProjectedFace[] = [];
  let cameraClass = "absolute inset-0 h-full w-full object-cover";
  let title = "Sin anclajes cercanos";
  if (!camera) cameraClass += " invisible";
  if (anchor) {
    title = anchor.name;
    if (mesh !== null) faces = projectDemoMesh(mesh,anchor.pose,orbit);
  }
  return <section className="mx-auto grid w-full max-w-lg gap-4">
    <Callout tone="info">Vista de demostración. La cámara es real, pero la posición del modelo sobre la imagen es una previsualización, no un anclaje AR espacial.</Callout>
    <div className="relative aspect-[3/4] overflow-hidden rounded-[16px] border border-line bg-[#172c27]">
      <video ref={video} muted playsInline className={cameraClass}/>
      <div className="absolute inset-x-0 top-0 bg-black/40 p-4 text-sm text-white">{title}</div>
      {anchor && faces.length > 0 && <svg aria-label="Previsualización tridimensional" role="img" viewBox="0 0 320 280" className="absolute inset-x-0 top-[18%] w-full drop-shadow-xl">{faces.map(face)}</svg>}
      {!anchor && <div className="absolute inset-0 grid place-items-center p-8 text-center text-white">No hay recursos dentro del radio de activación.</div>}
      {anchor && <div className="absolute inset-x-0 bottom-0 grid gap-1 bg-black/60 p-4 text-xs text-white">
        <span>Distancia horizontal: {anchor.distance.toFixed(1)} m · Radio: {anchor.radius} m</span>
        <span>Altitud relativa: {anchor.altitude} m · Escala: {anchor.pose.scale}</span>
      </div>}
    </div>
    <div className="flex flex-wrap gap-2">
      {!camera && <button type="button" className={buttonClass("primary")} onClick={startCamera}>Activar cámara</button>}
      {camera && <button type="button" className={buttonClass("ghost")} onClick={stopCamera}>Detener cámara</button>}
      <button type="button" className={buttonClass("ghost")} onClick={readPosition}>Leer ubicación local</button>
    </div>
    {cameraError && <Callout tone="warn">{cameraError}</Callout>}
    {positionError && <Callout tone="warn">{positionError}</Callout>}
    {position && <p className="break-words text-xs text-muted">Posición del dispositivo (no enviada): {position}</p>}
    {modelError && <Callout tone="warn">{modelError}</Callout>}
    {anchor && <section className="grid gap-3 rounded-[12px] border border-line bg-surface p-4">
      <label className="grid gap-1 text-sm font-medium">Anclaje
        <select className="h-9 rounded-[9px] border border-line bg-surface px-2" value={selected} onChange={changeAnchor}>{anchors.map(option)}</select>
      </label>
      <label className="grid gap-1 text-sm">Rotación manual del visor ({orbit}°)
        <input type="range" min="0" max="360" step="5" value={orbit} onChange={changeOrbit}/>
      </label>
      <p className="text-sm">{anchor.resource.description} · {anchor.resource.format}</p>
      <a className="text-sm text-accent hover:underline" href="/models/demo.gltf" download>Descargar recurso glTF de demostración</a>
      <h2 className="text-sm font-medium">Enlaces informativos</h2>
      {anchor.links.length > 0 && <ul className="grid gap-1 text-sm">{anchor.links.map(link)}</ul>}
      {anchor.links.length === 0 && <p className="text-sm text-muted">Sin enlaces.</p>}
    </section>}
  </section>;
}
