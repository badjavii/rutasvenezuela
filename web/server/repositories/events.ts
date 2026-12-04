import "server-only";
import type { Session } from "../db/session";
import { callProcedure, readFunction, textField } from "./routine";

export interface HitoKey { state: string; municipality: string; parish: string; name: string; }
export interface EventRow extends HitoKey { eventName: string; startDate: string; }

function keyValues(hito: HitoKey): string[] {
  return [hito.state, hito.municipality, hito.parish, hito.name];
}

function toEvent(row: Record<string, unknown>): EventRow {
  return {
    state: textField(row, "nombre_estado"),
    municipality: textField(row, "nombre_municipio"),
    parish: textField(row, "nombre_parroquia"),
    name: textField(row, "nombre_hito"),
    eventName: textField(row, "nombre_evento"),
    startDate: textField(row, "fecha_inicio"),
  };
}

export async function listEvents(session: Session, hito: HitoKey): Promise<EventRow[]> {
  // DATE como texto evita desplazamientos por zona horaria de JavaScript.
  const rows = await readFunction(session, "SELECT nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, nombre_evento, fecha_inicio::text AS fecha_inicio FROM rutasvzla.fn_consultar_eventos($1, $2, $3, $4)", keyValues(hito));
  return rows.map(toEvent);
}

export async function createEvent(session: Session, hito: HitoKey, eventName: string, startDate: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_registrar_evento($1, $2, $3, $4, $5, $6::date)", [...keyValues(hito), eventName, startDate]);
}

export async function updateEvent(session: Session, hito: HitoKey, eventName: string, startDate: string, newName: string, newDate: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_modificar_evento($1, $2, $3, $4, $5, $6::date, $7, $8::date)", [...keyValues(hito), eventName, startDate, newName, newDate]);
}

export async function deleteEvent(session: Session, hito: HitoKey, eventName: string, startDate: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_evento($1, $2, $3, $4, $5, $6::date)", [...keyValues(hito), eventName, startDate]);
}
