"use server";
/**
 * @file incident-actions.ts
 * @author Javier Otero
 * @brief Respuestas simuladas de registro, verificación, prórroga y cierre.
 * @warning Inhabilitadas en producción. La base de datos debe autorizar cada operación real.
 */
import type { FormState } from "@/lib/form-state";
import { submittedValues, submittedLists } from "@/lib/form-state";
import { incidentTargetError,incidentActionError,extensionError } from "./heritage-preview";
import { sampleIncident } from "./incident-sample";

function text(data: FormData,field: string): string {
  const value=data.get(field);
  if (typeof value==="string") return value.trim();
  return "";
}
function failure(message: string): FormState { return {status:"error",message:message,fieldErrors:{}}; }
function strings(data: FormData,name: string): string[] {
  const list: string[]=[];
  for (const value of data.getAll(name)) if (typeof value==="string") list.push(value);
  return list;
}

/**
 * Representa el resultado de HU-19 para visitante y funcionario.
 * @note El tipo enviado solo selecciona una variante de la muestra, no un rol real.
 */
export async function reportSample(_state:FormState,data:FormData):Promise<FormState> {
  if (process.env.NODE_ENV==="production") return failure("No disponible.");
  const errors: Record<string,string>={};
  const fields=["landmark","detected","estimated","severity","narrative"];
  for (const field of fields.slice(1)) if (text(data,field)==="") errors[field]="Campo obligatorio.";
  const target=incidentTargetError(text(data,"landmark"),strings(data,"segments"));
  if (target!=="") errors.landmark=target;
  if (!["bajo","medio","crítico"].includes(text(data,"severity"))) errors.severity="Elige una severidad válida.";
  const detected=text(data,"detected").slice(0,10);
  if (text(data,"estimated")<detected) errors.estimated="La fecha estimada no puede preceder la detección.";
  if (Object.keys(errors).length>0) return {status:"error",message:"Revisa los campos marcados.",fieldErrors:errors,values:{...submittedValues(data,fields),...submittedLists(data,["segments"])}};
  let status="preliminar, pendiente de verificación";
  if (text(data,"variant")==="funcionario") status="activa";
  return {status:"ok",message:"Muestra: reporte 25, estado "+status+". No se guardó ningún registro.",fieldErrors:{}};
}

/**
 * Representa HU-20/36/37 con los casos de error documentados.
 * @note No modifica el estado del fixture.
 */
export async function manageSample(_state:FormState,data:FormData):Promise<FormState> {
  if (process.env.NODE_ENV==="production") return failure("No disponible.");
  const row=sampleIncident(text(data,"id"));
  if (row===null) return failure("Reporte no reconocido.");
  const operation=text(data,"operation");
  const reason=incidentActionError(row.status,operation,row.competent);
  if (reason!=="") return failure(reason);
  if (operation==="prorrogar") {
    const issue=extensionError(row.limit,text(data,"date"),text(data,"reason"));
    if (issue!=="") return {status:"error",message:issue,fieldErrors:{date:issue},values:submittedValues(data,["date","reason"])};
  }
  if (operation==="verificar" && !["confirmar","descartar"].includes(text(data,"decision"))) return failure("Selecciona la decisión.");
  return {status:"ok",message:"Muestra: operación válida. No se modificó la incidencia.",fieldErrors:{}};
}
