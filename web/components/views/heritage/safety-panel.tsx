/**
 * @file safety-panel.tsx
 * @author Javier Otero
 * @brief Semáforo de seguridad VA-4 y explicación de incidencias activas.
 * @note El nivel lo calcula PostgreSQL; este componente no aplica umbrales.
 */
import { Badge } from "@/components/ui/badge";
import type { BadgeTone } from "@/components/ui/badge";
import { EmptyState } from "@/components/ui/empty-state";

export interface SafetyIncident { id:number; severity:string; narrative:string; detected:string; }
export interface SafetyResult { level:"verde"|"amarillo"|"rojo"; average:number|null; count:number; incidents:SafetyIncident[]; }

function tone(level:SafetyResult["level"]):BadgeTone {
  if (level==="verde") return "ok";
  if (level==="amarillo") return "warn";
  return "crit";
}

/** @brief Representa el resultado del gestor mediante color y etiqueta textual. */
export function SafetyBadge({result}:{result:SafetyResult}) {
  return <Badge dot tone={tone(result.level)}>Seguridad: {result.level}</Badge>;
}

/**
 * Muestra el nivel, promedio y reportes que explican el resultado.
 * @param result - Indicadores e incidencias activas previamente autorizados.
 */
export function SafetyPanel({result}:{result:SafetyResult}) {
  let average="Aún no hay valoraciones";
  if (result.average!==null) average=result.average.toFixed(1)+" / 5";
  function incident(row:SafetyIncident) {
    let severity:BadgeTone="warn";
    if (row.severity==="crítico") severity="crit";
    return <li key={row.id} className="grid gap-2 border-t border-line px-4 py-4">
      <div className="flex flex-wrap items-center gap-2"><span className="num font-medium">#{row.id}</span><Badge tone={severity}>{row.severity}</Badge><span className="text-xs text-muted">{row.detected}</span></div>
      <p className="text-sm">{row.narrative}</p>
    </li>;
  }
  return <section className="grid gap-4">
    <div className="grid gap-3 rounded-[12px] border border-line bg-surface p-5 sm:grid-cols-3">
      <div><p className="text-xs text-muted">Nivel de seguridad</p><div className="mt-2"><SafetyBadge result={result}/></div></div>
      <div><p className="text-xs text-muted">Promedio percibido</p><p className="num mt-2 font-semibold">{average}</p><p className="text-xs text-muted">{result.count} valoraciones</p></div>
      <div><p className="text-xs text-muted">Incidencias activas</p><p className="num mt-2 text-xl font-semibold">{result.incidents.length}</p></div>
    </div>
    <div className="rounded-[12px] border border-line bg-surface">
      <h2 className="px-4 pt-4 text-sm font-semibold">Incidencias que explican el nivel</h2>
      {result.incidents.length===0 && <EmptyState title="No hay incidencias activas">La ruta no presenta incidencias activas en este resultado.</EmptyState>}
      {result.incidents.length>0 && <ul className="mt-3">{result.incidents.map(incident)}</ul>}
    </div>
  </section>;
}
