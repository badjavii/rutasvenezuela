/**
 * @file territory.ts
 * @author Javier Otero
 * @brief Repositorio de estados, municipios y parroquias.
 * @security La sesión se recibe de la aplicación; el gestor valida autorización de negocio.
 */
import "server-only";
import type { Session } from "../db/session";
import { callProcedure, readFunction, textField } from "./routine";

export interface StateRow { name: string; }
export interface MunicipalityRow { state: string; name: string; }
export interface ParishRow { state: string; municipality: string; name: string; }

function toState(row: Record<string, unknown>): StateRow {
  return { name: textField(row, "nombre_estado") };
}

function toMunicipality(row: Record<string, unknown>): MunicipalityRow {
  return { state: textField(row, "nombre_estado"), name: textField(row, "nombre_municipio") };
}

function toParish(row: Record<string, unknown>): ParishRow {
  return { state: textField(row, "nombre_estado"), municipality: textField(row, "nombre_municipio"), name: textField(row, "nombre_parroquia") };
}

/**
 * Recupera el listado de estados mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function listStates(session: Session): Promise<StateRow[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_estados()", []);
  return rows.map(toState);
}

/**
 * Solicita el registro de estado mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function createState(session: Session, name: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_registrar_estado($1)", [name]);
}

/**
 * Solicita la modificación de estado mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function updateState(session: Session, oldName: string, newName: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_modificar_estado($1, $2)", [oldName, newName]);
}

/**
 * Solicita la eliminación de estado mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function deleteState(session: Session, name: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_estado($1)", [name]);
}

/**
 * Recupera el listado de municipios mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function listMunicipalities(session: Session, state: string): Promise<MunicipalityRow[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_municipios($1)", [state]);
  return rows.map(toMunicipality);
}

/**
 * Solicita el registro de municipio mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function createMunicipality(session: Session, state: string, name: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_registrar_municipio($1, $2)", [state, name]);
}

/**
 * Solicita la modificación de municipio mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function updateMunicipality(session: Session, oldState: string, oldName: string, newState: string, newName: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_modificar_municipio($1, $2, $3, $4)", [oldState, oldName, newState, newName]);
}

/**
 * Solicita la eliminación de municipio mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function deleteMunicipality(session: Session, state: string, name: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_municipio($1, $2)", [state, name]);
}

/**
 * Recupera el listado de parroquias mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function listParishes(session: Session, state: string, municipality: string): Promise<ParishRow[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_parroquias($1, $2)", [state, municipality]);
  return rows.map(toParish);
}

/**
 * Solicita el registro de parroquia mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function createParish(session: Session, state: string, municipality: string, name: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_registrar_parroquia($1, $2, $3)", [state, municipality, name]);
}

/**
 * Solicita la modificación de parroquia mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function updateParish(session: Session, oldState: string, oldMunicipality: string, oldName: string, newState: string, newMunicipality: string, newName: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_modificar_parroquia($1, $2, $3, $4, $5, $6)", [oldState, oldMunicipality, oldName, newState, newMunicipality, newName]);
}

/**
 * Solicita la eliminación de parroquia mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function deleteParish(session: Session, state: string, municipality: string, name: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_parroquia($1, $2, $3)", [state, municipality, name]);
}

