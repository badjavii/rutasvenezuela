"use server";
/**
 * @file reviews.ts
 * @author Javier Otero
 * @brief Server Action real HU-22, independiente de la muestra.
 */
import {revalidatePath} from "next/cache";
import type {FormState} from "@/lib/form-state";
import type {Session} from "../db/session";
import {getVerifiedSession} from "../db/verified-session";
import {recordAudit,withAuditScope} from "../db/audit";
import {publishReview} from "../review-publication";

/** @brief Publica con sesión verificada y refresca objetivos tras confirmar. */
export async function publishReviewAction(_previous:FormState,data:FormData):Promise<FormState> {
  async function execute():Promise<FormState> {
    let session:Session|null=null;
    try {
      session=await getVerifiedSession();
      if (session===null || session.role!=="rol_visitante") {
        recordAudit("action","publishReviewAction",session,"denied");
        return {status:"error",message:"No hay una sesión autorizada.",fieldErrors:{}};
      }
      const result=await publishReview(session,data);
      if (result.status==="ok") revalidatePath("/mis-recorridos/evaluar");
      if (result.status==="ok") recordAudit("action","publishReviewAction",session,"succeeded");
      else recordAudit("action","publishReviewAction",session,"failed");
      return result;
    } catch {
      recordAudit("action","publishReviewAction",session,"failed");
      return {status:"error",message:"No se pudo completar la operación.",fieldErrors:{}};
    }
  }
  return withAuditScope(execute);
}
