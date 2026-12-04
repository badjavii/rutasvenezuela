/**
 * @file institutions.ts
 * @author Javier Otero
 * @brief Repositorio de instituciones y competencias territoriales.
 * @security La sesión se recibe de la aplicación; el gestor valida autorización de negocio.
 */
import "server-only";
import type { Session } from "../db/session";
import { callProcedure, readFunction, textField } from "./routine";

export interface MunicipalityKey { state: string; municipality: string; }
export interface InstitutionRow { rif: string; name: string; level: string; liaison: string; decree: string; }
export interface InstitutionDraft extends InstitutionRow { municipalities: MunicipalityKey[]; }
export interface CompetencyRow extends MunicipalityKey { rif: string; }

function toInstitution(row: Record<string, unknown>): InstitutionRow {
  return {
    rif: textField(row, "rif_institucional"),
    name: textField(row, "denominacion"),
    level: textField(row, "nivel_territorial"),
    liaison: textField(row, "funcionario_enlace"),
    decree: textField(row, "decreto_adscripcion"),
  };
}

function toCompetency(row: Record<string, unknown>): CompetencyRow {
  return { rif: textField(row, "rif_institucional"), state: textField(row, "nombre_estado"), municipality: textField(row, "nombre_municipio") };
}

function municipalitiesJson(municipalities: MunicipalityKey[]): string {
  const values: { nombre_estado: string; nombre_municipio: string }[] = [];
  for (const item of municipalities) {
    values.push({ nombre_estado: item.state, nombre_municipio: item.municipality });
  }
  return JSON.stringify(values);
}

/**
 * Recupera el listado de instituciones mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function listInstitutions(session: Session): Promise<InstitutionRow[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_entes()", []);
  return rows.map(toInstitution);
}

/**
 * Recupera el listado de competencias mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function listCompetencies(session: Session, rif: string): Promise<CompetencyRow[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_competencias($1)", [rif]);
  return rows.map(toCompetency);
}

/**
 * Solicita el registro de institución mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function createInstitution(session: Session, draft: InstitutionDraft, password: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_registrar_ente($1, $2, $3, $4, $5, $6, $7::jsonb)", [draft.rif, draft.name, draft.level, draft.liaison, draft.decree, password, municipalitiesJson(draft.municipalities)]);
}

/**
 * Solicita la modificación de institución mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function updateInstitution(session: Session, oldRif: string, draft: InstitutionDraft, password: string | null): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_modificar_ente($1, $2, $3, $4, $5, $6, $7, $8::jsonb)", [oldRif, draft.rif, draft.name, draft.level, draft.liaison, draft.decree, password, municipalitiesJson(draft.municipalities)]);
}

/**
 * Solicita la eliminación de institución mediante la rutina del gestor.
 * @param session - Contexto de sesión validado por el servidor.
 */
export async function deleteInstitution(session: Session, rif: string): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_eliminar_ente($1)", [rif]);
}
