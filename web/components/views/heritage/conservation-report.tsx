/**
 * @file conservation-report.tsx
 * @author Javier Otero
 * @brief Presentación del reporte institucional RP-1.
 * @note Los conteos y promedios llegan calculados por el gestor.
 */
import { PageHeader } from "@/components/ui/page-header";
import { EmptyState } from "@/components/ui/empty-state";
import { buttonClass } from "@/components/ui/button";
export interface ConservationMetrics { available:number; restoring:number; temporary:number; permanent:number; active:number; critical:number; averageDays:number|null; }
export interface ConservationScope { state:string; municipality:string; }
const INPUT="h-9 rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px]";
function Metric({label,value}:{label:string;value:string}) {
  return <div className="rounded-[10px] border border-line bg-surface px-4 py-4"><p className="text-xs text-muted">{label}</p><p className="num mt-2 text-[25px] font-semibold tracking-tight">{value}</p></div>;
}

/**
 * Renderiza filtros territoriales e indicadores de conservación e incidencias.
 * @param props - Filtros, municipios de competencia e indicadores ya calculados.
 */
export function ConservationReport(props:{basePath:string;scope:ConservationScope[];state:string;municipality:string;metrics:ConservationMetrics|null}) {
  const states=[...new Set(props.scope.map(stateName))];
  function stateName(item:ConservationScope):string{return item.state;}
  function stateOption(value:string){return <option key={value} value={value}>{value}</option>;}
  function municipalityOption(item:ConservationScope){return <option key={item.state+"/"+item.municipality} value={item.municipality}>{item.municipality} · {item.state}</option>;}
  const m=props.metrics;
  let average="Sin resoluciones";
  if(m!==null&&m.averageDays!==null)average=m.averageDays.toFixed(1)+" días";
  return <>
    <PageHeader title="Conservación e incidencias" description="Estado del patrimonio en los municipios de competencia institucional."/>
    <form action={props.basePath} method="get" className="mt-5 flex flex-wrap items-end gap-3 rounded-[12px] border border-line bg-surface p-4">
      <label className="grid gap-1.5 text-sm">Estado<select name="estado" className={INPUT} defaultValue={props.state}><option value="">Todos</option>{states.map(stateOption)}</select></label>
      <label className="grid gap-1.5 text-sm">Municipio<select name="municipio" className={INPUT} defaultValue={props.municipality}><option value="">Todos</option>{props.scope.map(municipalityOption)}</select></label>
      <button type="submit" className={buttonClass("primary")}>Aplicar filtros</button>
    </form>
    {m===null && <div className="mt-5 rounded-[12px] border border-line bg-surface"><EmptyState title="Sin resultados">No hay datos de conservación para el territorio seleccionado.</EmptyState></div>}
    {m!==null && <section className="mt-6 grid gap-5">
      <h2 className="text-sm font-semibold">Estado operativo de los hitos</h2>
      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4"><Metric label="Disponibles" value={String(m.available)}/><Metric label="En restauración" value={String(m.restoring)}/><Metric label="Clausurados temporalmente" value={String(m.temporary)}/><Metric label="Cerrados permanentemente" value={String(m.permanent)}/></div>
      <h2 className="text-sm font-semibold">Gestión de incidencias</h2>
      <div className="grid gap-3 sm:grid-cols-3"><Metric label="Incidencias activas" value={String(m.active)}/><Metric label="Críticas activas" value={String(m.critical)}/><Metric label="Tiempo promedio de resolución" value={average}/></div>
    </section>}
  </>;
}
