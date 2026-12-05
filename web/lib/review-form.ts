/**
 * @file review-form.ts
 * @author Javier Otero
 * @brief Adaptación de campos de V06 al contrato de publicación.
 * @note Solo verifica formato; PostgreSQL decide pertenencia y elegibilidad.
 */
import { decodeKeyParts } from "./key-parts";

export interface ReviewFormDraft {
  tripId: number;
  kind: "ruta" | "hito";
  key: string[];
  experience: number;
  safety: number;
  opinion: string;
}
export interface ParsedReview {
  draft: ReviewFormDraft | null;
  errors: Record<string,string>;
}

function text(data: FormData, name: string): string {
  const value = data.get(name);
  if (typeof value === "string") return value;
  return "";
}

/**
 * Lee claves y calificaciones de un formulario.
 * @param data - Campos enviados por la presentación, no confiables.
 * @returns Borrador tipado o errores de formato.
 * @rr RR-94
 */
export function parseReviewForm(data: FormData): ParsedReview {
  const errors: Record<string,string> = {};
  const trip = text(data,"trip");
  const tripId = Number(trip);
  if (!/^[1-9][0-9]*$/.test(trip) || !Number.isSafeInteger(tripId) || tripId > 2147483647) errors.trip="Recorrido inválido.";
  const kind = text(data,"kind");
  const lengths = [100,100,100];
  if (kind === "hito") lengths.push(100);
  if (kind !== "ruta" && kind !== "hito") errors.kind="Selecciona un objetivo válido.";
  const key = decodeKeyParts(text(data,"target"),lengths);
  if (key === null) errors.target="Selecciona una ruta o un hito.";
  const experience = text(data,"experience");
  const safety = text(data,"safety");
  if (!/^[1-5]$/.test(experience)) errors.experience="Elige una calificación de 1 a 5.";
  if (!/^[1-5]$/.test(safety)) errors.safety="Elige un índice de seguridad de 1 a 5.";
  const opinion = data.get("opinion");
  if (typeof opinion !== "string") errors.opinion="Introduce una opinión textual.";
  if (Object.keys(errors).length > 0 || key === null || typeof opinion !== "string" || (kind !== "ruta" && kind !== "hito")) return {draft:null,errors:errors};
  return {draft:{tripId:tripId,kind:kind,key:key,experience:Number(experience),safety:Number(safety),opinion:opinion},errors:errors};
}
