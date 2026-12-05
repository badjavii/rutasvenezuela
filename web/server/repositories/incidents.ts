/**
 * @file incidents.ts
 * @author Javier Otero
 * @brief Repositorio de reportes, verificación, prórroga y cierre (HU-19, HU-20, HU-36 y HU-37).
 * @security Requiere una sesión validada por la capa de aplicación;
 * la identidad y autorización de negocio se comprueban en PostgreSQL.
 */
import "server-only";
import type { Session } from "../db/session";
import type { HitoKey } from "./events";
import { landmarkJson, segmentJson } from "./heritage";
import type { SegmentKey } from "./heritage";
import { callProcedure, readFunction } from "./routine";
import { integerOutput, procedureOutput, readObject, readObjects } from "./routine-result";
import type { RoutineObject } from "./routine-result";

export interface IncidentDraft {
  detectedAt: string;
  estimatedDate: string;
  severity: string;
  narrative: string;
  landmark: HitoKey | null;
  segments: SegmentKey[];
}

/**
 * Registra una incidencia y recupera el número asignado por PostgreSQL.
 * @param session - Sesión de visitante, guía o funcionario validada.
 * @param draft - Datos del reporte y objetivos afectados.
 * @returns Identificador OUT p_reporte.
 * @security La cuenta y el estado inicial no son parámetros: los deriva el gestor.
 * @see sp_reportar_incidencia
 */
export async function reportIncident(session: Session,draft: IncidentDraft): Promise<number> {
  let landmark: string | null = null;
  if (draft.landmark !== null) {
    landmark = JSON.stringify(landmarkJson(draft.landmark));
  }
  const segments = draft.segments.map(segmentJson);
  const result = await procedureOutput(session,"CALL rutasvzla.sp_reportar_incidencia($1::timestamp, $2::date, $3, $4, $5::jsonb, $6::jsonb, NULL)",[draft.detectedAt,draft.estimatedDate,draft.severity,draft.narrative,landmark,JSON.stringify(segments)],"p_reporte");
  return integerOutput(result);
}

/** @brief Lista incidencias según la competencia del funcionario. */
export async function listIncidents(session: Session): Promise<RoutineObject[]> {
  return readFunction(session,"SELECT * FROM rutasvzla.fn_consultar_incidencias()",[]);
}

/** @brief Confirma o descarta una incidencia preliminar mediante el gestor. */
export async function verifyIncident(session: Session,report: number,confirm: boolean,severity: string | null): Promise<void> {
  await callProcedure(session,"CALL rutasvzla.sp_verificar_incidencia($1, $2, $3)",[report,confirm,severity]);
}

/** @brief Solicita una prórroga; el gestor valida plazo y justificación. */
export async function extendIncident(session: Session,report: number,date: string,reason: string): Promise<void> {
  await callProcedure(session,"CALL rutasvzla.sp_prorrogar_incidencia($1, $2::date, $3)",[report,date,reason]);
}

/** @brief Solicita el cierre; el gestor comprueba estado y competencia. */
export async function closeIncident(session: Session,report: number): Promise<void> {
  await callProcedure(session,"CALL rutasvzla.sp_cerrar_incidencia($1)",[report]);
}

/** @brief Opciones de objetivos públicos para reportar sin SELECT directo de tablas. */
export async function listIncidentTargets(session:Session):Promise<RoutineObject> {
  return readObject(session,"SELECT rutasvzla.fn_consultar_objetivos_incidencia() AS result",[]);
}
/** @brief Reportes autorizados con plazo efectivo y objetivo. */
export async function listIncidentDetails(session:Session):Promise<RoutineObject[]> {
  return readObjects(session,"SELECT rutasvzla.fn_detalle_incidencias_gestion() AS result",[]);
}
