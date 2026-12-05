/**
 * @file incident-sample.ts
 * @author Javier Otero
 * @brief Incidencias ficticias de V09/V12.
 * @note No son datos persistidos ni acreditan competencia institucional.
 */
export interface SampleIncident {
  id: number;
  target: string;
  severity: string;
  status: string;
  detected: string;
  limit: string;
  narrative: string;
  competent: boolean;
}
export const INCIDENTS: SampleIncident[] = [
  {id:21,target:"Galería de demostración · Chacao",severity:"medio",status:"preliminar",detected:"2026-12-04 09:00",limit:"2026-12-08",narrative:"Se reporta un acceso temporalmente obstruido.",competent:true},
  {id:22,target:"Vía de muestra · Tramo 1",severity:"crítico",status:"activa",detected:"2026-12-04 10:00",limit:"2026-12-08",narrative:"Se reporta una interrupción de la vía.",competent:true},
  {id:23,target:"Vía de muestra · Tramo 2",severity:"bajo",status:"vencida",detected:"2026-11-28 09:00",limit:"2026-12-01",narrative:"Se reporta deterioro de señalización.",competent:true},
  {id:24,target:"Otro municipio (escenario simulado)",severity:"medio",status:"activa",detected:"2026-12-04 11:00",limit:"2026-12-08",narrative:"Escenario de rechazo por competencia, no un registro visible en producción.",competent:false}
];

/** @brief Busca únicamente registros de ejemplo conocidos. */
export function sampleIncident(value: string): SampleIncident | null {
  for (const row of INCIDENTS) if (String(row.id)===value) return row;
  return null;
}
