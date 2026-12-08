"use server";
/**
 * @file actions.ts
 * @author Javier Otero
 * @brief Simula respuestas de publicación de HU-22 en desarrollo.
 * @warning No publica ni autentica; nunca se ejecuta en producción.
 */
import { parseReviewForm } from "@/lib/review-form";
import { submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";
import { sampleTarget } from "./sample";

/** @brief Representa los resultados de aceptación y rechazo, sin persistencia. */
export async function publishReviewSample(_state: FormState,data: FormData): Promise<FormState> {
  if (process.env.NODE_ENV === "production") return {status:"error",message:"No disponible.",fieldErrors:{}};
  const values = submittedValues(data,["trip","kind","target","experience","safety","opinion"]);
  const parsed = parseReviewForm(data);
  if (parsed.draft === null) return {status:"error",message:"Revisa los campos marcados.",fieldErrors:parsed.errors,values:values};
  const draft=parsed.draft;
  const target=sampleTarget(draft.tripId,draft.kind,draft.key);
  if (target === null) return {status:"error",message:"El objetivo no corresponde al recorrido de muestra.",fieldErrors:{},values:values};
  if (!target.eligible) {
    let message="El recorrido no permite evaluar este objetivo.";
    if (target.previousCode !== null) message="Ya existe una evaluación de ese objetivo para este recorrido (RR-100).";
    return {status:"error",message:message,fieldErrors:{},values:values};
  }
  return {status:"ok",message:"Muestra: evaluación aceptada. No se guardó ningún registro.",fieldErrors:{}};
}
