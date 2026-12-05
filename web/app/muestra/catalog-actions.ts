"use server";
/**
 * @file catalog-actions.ts
 * @author Javier Otero
 * @brief Respuestas de formulario exclusivamente de las muestras V14/V15.
 * @warning No accede a PostgreSQL ni autentica usuarios.
 */
import type { FormState } from "@/lib/form-state";
import { submittedValues, submittedLists } from "@/lib/form-state";
import { catalogConfig, catalogKey } from "./catalog-sample";
import type { CatalogRow } from "./catalog-sample";
import { catalogConflict } from "./heritage-preview";

function text(data: FormData,field: string): string {
  const value = data.get(field);
  if (typeof value === "string") return value.trim();
  return "";
}
function error(message: string): FormState {
  return {status:"error",message:message,fieldErrors:{}};
}
function rowKey(row: CatalogRow): string { return row.key; }

/**
 * Representa el guardado y los rechazos previstos del catálogo.
 * @note Los campos se conservan al fallar. No se modifica ningún fixture.
 */
export async function saveCatalogSample(_state: FormState,data: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") return error("No disponible.");
  const config = catalogConfig(text(data,"tab"));
  if (config === null) return error("Catálogo desconocido.");
  const previous = text(data,"previous");
  const fields: Record<string,string> = {};
  const values: Record<string,string> = {};
  const lists: string[] = [];
  const singles: string[] = [];
  // Preparar campos y comprobar formatos representables.
  for (const field of config.fields) {
    if (field.kind === "multiple") {
      lists.push(field.name);
      if (field.required && data.getAll(field.name).length === 0) fields[field.name]="Selecciona al menos un registro.";
      continue;
    }
    singles.push(field.name);
    const value = text(data,field.name);
    values[field.name] = value;
    if (field.required && value === "") fields[field.name]="Campo obligatorio.";
    if (field.kind === "number" && value !== "" && !Number.isFinite(Number(value))) fields[field.name]="Escribe un número válido.";
    if (field.kind === "select" && value !== "" && field.options !== undefined) {
      let known = false;
      for (const item of field.options) if (item.value === value) known = true;
      if (!known) fields[field.name]="Opción no reconocida.";
    }
  }
  if (config.tab === "hitos" && values.libre === "No" && (!values.dia || !values.apertura || !values.cierre || values.cierre <= values.apertura)) {
    fields.dia = "Indica un intervalo de visita válido.";
  }
  if (config.tab === "hitos" && values.libre === "Sí" && (values.dia || values.apertura || values.cierre)) {
    fields.dia = "El libre acceso no requiere horario.";
  }
  // Representar duplicados únicamente después de comprobar los campos.
  if (Object.keys(fields).length === 0 && catalogConflict(config.rows.map(rowKey),catalogKey(config.tab,values),previous)) {
    if (config.tab === "recursos") fields.id = "Ya existe un recurso con ese identificador.";
    else if (config.tab === "anclajes") fields.latitud = "Ya existe un anclaje con esa clave.";
    else fields.nombre = "Ya existe un registro con esa clave.";
  }
  if (Object.keys(fields).length > 0) {
    return {status:"error",message:"Revisa los campos marcados.",fieldErrors:fields,values:{...submittedValues(data,singles),...submittedLists(data,lists)}};
  }
  return {status:"ok",message:"Muestra: operación válida. No se guardó ningún dato.",fieldErrors:{}};
}

/** @brief Representa la eliminación permitida o bloqueada por dependencias. */
export async function deleteCatalogSample(_state: FormState,data: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") return error("No disponible.");
  const config = catalogConfig(text(data,"tab"));
  if (config === null) return error("Catálogo desconocido.");
  for (const row of config.rows) {
    if (row.key === text(data,"key")) {
      if (row.blocked !== "") return error(row.blocked);
      return {status:"ok",message:"Muestra: no se eliminó ningún registro.",fieldErrors:{}};
    }
  }
  return error("Registro no reconocido.");
}
