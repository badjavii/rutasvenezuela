/**
 * @file routine-result.ts
 * @author Javier Otero
 * @brief Lectura de resultados JSON y parámetros de salida de rutinas.
 * @security Requiere una sesión validada por la capa de aplicación;
 * la identidad y autorización de negocio se comprueban en PostgreSQL.
 */
import "server-only";
import type { Session } from "../db/session";
import { withActor } from "../db/actor";
import type { DatabaseClient } from "../db/actor";
import { readFunction } from "./routine";

export type RoutineObject = Record<string, unknown>;

/** @brief Verifica la estructura mínima de un objeto devuelto por PostgreSQL. */
export function isRoutineObject(value: unknown): value is RoutineObject {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

/**
 * Recupera una salida de un CALL con parámetro OUT.
 * @param session - Sesión validada por el servidor.
 * @param statement - Sentencia SQL constante del repositorio.
 * @param values - Parámetros de entrada enlazados.
 * @param column - Nombre de la columna OUT.
 * @returns Valor recibido, que el repositorio debe validar.
 * @throws Error si el gestor no devuelve exactamente una fila.
 */
export async function procedureOutput(session: Session, statement: string, values: unknown[], column: string): Promise<unknown> {
  async function operation(client: DatabaseClient): Promise<unknown> {
    const result = await client.query(statement, values);
    // Validar antes de confirmar la transacción del invocador.
    if (result.rows.length !== 1 || !(column in result.rows[0])) {
      throw new Error("Salida de procedimiento inesperada.");
    }
    const value: unknown = result.rows[0][column];
    if (value === null || value === undefined) {
      throw new Error("Salida de procedimiento vacía.");
    }
    return value;
  }
  return withActor(session, operation);
}

/** @brief Recupera el valor JSON de una función escalar. */
async function scalar(session: Session, statement: string, values: unknown[]): Promise<unknown> {
  const rows = await readFunction(session, statement, values);
  if (rows.length !== 1) {
    throw new Error("Respuesta inesperada del gestor.");
  }
  return rows[0].result;
}

/** @brief Recupera una ficha o reporte y comprueba que sea un objeto JSON. */
export async function readObject(session: Session, statement: string, values: unknown[]): Promise<RoutineObject> {
  const result = await scalar(session, statement, values);
  if (!isRoutineObject(result)) {
    throw new Error("El gestor no devolvió un objeto.");
  }
  return result;
}

/** @brief Recupera una colección JSON de objetos, incluso cuando está vacía. */
export async function readObjects(session: Session, statement: string, values: unknown[]): Promise<RoutineObject[]> {
  const result = await scalar(session, statement, values);
  if (!Array.isArray(result)) {
    throw new Error("El gestor no devolvió una colección.");
  }
  const rows: RoutineObject[] = [];
  for (const item of result) {
    if (!isRoutineObject(item)) {
      throw new Error("Elemento inesperado del gestor.");
    }
    rows.push(item);
  }
  return rows;
}

/** @brief Comprueba el identificador entero generado por una rutina. */
export function integerOutput(value: unknown): number {
  if (typeof value !== "number" || !Number.isSafeInteger(value) || value <= 0) {
    throw new Error("Identificador generado inválido.");
  }
  return value;
}

/** @brief Comprueba el código textual generado por una rutina. */
export function stringOutput(value: unknown): string {
  if (typeof value !== "string" || value.length === 0) {
    throw new Error("Código generado inválido.");
  }
  return value;
}
