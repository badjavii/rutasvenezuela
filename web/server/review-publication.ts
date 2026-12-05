/**
 * @file review-publication.ts
 * @author Javier Otero
 * @brief Servicio de aplicación para la consulta y publicación de HU-22.
 * @security No es Server Action pública. El invocador debe obtener la sesión
 * de la autenticación real; nunca aceptar identidad del formulario.
 */
import "server-only";
import type { Session } from "./db/session";
import { listReviewTargets, publishRouteReview, publishLandmarkReview } from "./repositories/evaluations";
import { toReviewTrip } from "@/lib/review-targets";
import type { ReviewTrip } from "@/lib/review-targets";
import { parseReviewForm } from "@/lib/review-form";
import { submittedValues } from "@/lib/form-state";
import type { FormState } from "@/lib/form-state";

const FIELDS = ["trip","kind","target","experience","safety","opinion"];

/** @brief Recupera objetivos propios desde el gestor y adapta su respuesta. */
export async function loadReviewTrips(session: Session): Promise<ReviewTrip[]> {
  const rows = await listReviewTargets(session);
  return rows.map(toReviewTrip);
}

/**
 * Publica una evaluación mediante el repositorio protegido.
 * @param session - Sesión previamente validada por el servidor.
 * @param data - Formulario no confiable, sujeto a validación de formato.
 * @returns Resultado y código generado por el gestor o error de operación.
 * @security Las reglas y la autorización son comprobadas nuevamente en PostgreSQL.
 */
export async function publishReview(session: Session,data: FormData): Promise<FormState> {
  const parsed = parseReviewForm(data);
  const values = submittedValues(data,FIELDS);
  if (parsed.draft === null) return {status:"error",message:"Revisa los campos marcados.",fieldErrors:parsed.errors,values:values};
  const draft = parsed.draft;
  const rating = {experience:draft.experience,safety:draft.safety,opinion:draft.opinion};
  try {
    let code: string;
    if (draft.kind === "ruta") {
      code = await publishRouteReview(session,draft.tripId,{state:draft.key[0],municipality:draft.key[1],name:draft.key[2]},rating);
    } else {
      code = await publishLandmarkReview(session,draft.tripId,{state:draft.key[0],municipality:draft.key[1],parish:draft.key[2],name:draft.key[3]},rating);
    }
    return {status:"ok",message:"Evaluación publicada. Código de reseña: "+code,fieldErrors:{}};
  } catch (error: unknown) {
    // Traducir SQLSTATE conocidos sin exponer detalles internos del gestor.
    let message = "No se pudo publicar la evaluación.";
    if (typeof error === "object" && error !== null && "code" in error) {
      if (error.code === "42501") message = "El recorrido no está autorizado.";
      if (error.code === "23514") message = "El recorrido o la evaluación no cumple las reglas de publicación. Actualiza los objetivos disponibles.";
      if (error.code === "23503") message = "El objetivo ya no está disponible.";
      if (error.code === "23505") message = "No se pudo generar un código único. Inténtalo de nuevo.";
    }
    return {status:"error",message:message,fieldErrors:{},values:values};
  }
}
