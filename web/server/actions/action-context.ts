/**
 * @file action-context.ts
 * @author Javier Otero
 * @brief Frontera de sesión y manejo seguro de respuestas de Server Actions.
 */
import "server-only";
import { revalidatePath } from "next/cache";
import { getVerifiedSession } from "../db/verified-session";
import { recordAudit, withAuditScope } from "../db/audit";
import type { ActorRole,Session } from "../db/session";
import type { FormState } from "@/lib/form-state";
import { submittedValues,submittedLists } from "@/lib/form-state";
import { decodeKeyParts } from "@/lib/key-parts";

/** @brief Crea un error de formato identificado por campo. */
export function fieldInputError(field:string,message:string):Error & {field:string} {
  return Object.assign(new Error(message),{field:field});
}

/** @brief Lee un campo de texto sin confiar en datos ocultos del formulario. */
export function field(data:FormData,name:string,max=10000,required=true):string {
  const value=data.get(name);
  if (value===null && !required) return "";
  if (typeof value!=="string" || value.length>max || (required && value.trim()==="")) {
    throw fieldInputError(name,"Campo obligatorio o formato inválido.");
  }
  return value;
}

/** @brief Lee una clave compuesta con la longitud del modelo. */
export function parts(value:string,lengths:number[],name:string):string[] {
  const result=decodeKeyParts(value,lengths);
  if (result===null) throw fieldInputError(name,"Identificador inválido.");
  return result;
}

/** @brief Lee un número finito, sin aceptar campos vacíos ni coerciones ambiguas. */
export function numeric(value:string,name:string,integer=false):number {
  const result=Number(value);
  if (!/^-?(?:[0-9]+(?:\.[0-9]+)?|\.[0-9]+)$/.test(value) || !Number.isFinite(result) ||
      (integer && (!Number.isInteger(result) || result<=0 || result>2147483647))) {
    throw fieldInputError(name,"Número inválido.");
  }
  return result;
}

/** @brief Recupera una lista de textos enviados, con límites de tamaño. */
export function fields(data:FormData,name:string):string[] {
  const values=data.getAll(name);
  if (values.length>1000) throw fieldInputError(name,"Demasiados valores.");
  const result:string[]=[];
  for (const value of values) {
    if (typeof value!=="string" || value.length>2000 || value.trim()==="") throw fieldInputError(name,"Valor inválido.");
    result.push(value);
  }
  return result;
}

/** @brief Lee fecha o fecha/hora en el formato del formulario; el gestor valida calendario y reglas. */
export function dateField(data:FormData,name:string,datetime=false):string {
  const value=field(data,name,30);
  let pattern=/^\d{4}-\d{2}-\d{2}$/;
  if (datetime) pattern=/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(?::\d{2})?$/;
  if (!pattern.test(value)) throw fieldInputError(name,"Fecha inválida.");
  return value;
}

export type ProtectedOperation=(session:Session)=>Promise<string>;

/**
 * Invoca una operación solo tras verificar sesión y rol permitido.
 * @param allowed - Roles admitidos en el contrato de la operación.
 * @param data - Formulario no confiable.
 * @param safeFields - Lista explícita de campos que se pueden devolver al cliente.
 * @param safeLists - Listas no sensibles que se conservan ante un error.
 * @param paths - Rutas conocidas que se invalidan tras éxito.
 * @param operation - Invocación del repositorio, nunca SQL del navegador.
 * @note El gestor comprueba de nuevo propiedad, competencia y reglas.
 */
export async function protectedAction(allowed:readonly ActorRole[],data:FormData,safeFields:string[],safeLists:string[],paths:string[],operation:ProtectedOperation,operationName:string):Promise<FormState> {
  async function execute():Promise<FormState> {
  let session:Session|null=null;
  try {
    session=await getVerifiedSession();
    if (session===null || !allowed.includes(session.role)) {
      recordAudit("action",operationName,session,"denied");
      return {status:"error",message:"No hay una sesión autorizada para esta operación.",fieldErrors:{}};
    }
    const message=await operation(session);
    for (const path of paths) revalidatePath(path);
    recordAudit("action",operationName,session,"succeeded");
    return {status:"ok",message:message,fieldErrors:{}};
  } catch(error:unknown) {
    recordAudit("action",operationName,session,"failed");
    const values={...submittedValues(data,safeFields),...submittedLists(data,safeLists)};
    if (error instanceof Error && "field" in error && typeof error.field==="string") return {status:"error",message:"Revisa los campos marcados.",fieldErrors:{[error.field]:error.message},values:values};
    let message="No se pudo completar la operación.";
    if (typeof error==="object" && error!==null && "code" in error) {
      if (error.code==="42501") message="Operación no autorizada.";
      if (error.code==="23505") message="Ya existe un registro con esos datos.";
      if (error.code==="23503") message="Hay dependencias o referencias que impiden la operación.";
      if (error.code==="23514" || error.code==="22023" || error.code==="22007" || error.code==="22008") message="Los datos no cumplen las restricciones del gestor.";
      if (error.code==="P0002") message="El registro ya no está disponible.";
    }
    return {status:"error",message:message,fieldErrors:{},values:values};
  }
  }
  return withAuditScope(execute);
}
