/**
 * @file review-targets.ts
 * @author Javier Otero
 * @brief Contrato de presentación de los recorridos y objetivos de HU-22.
 */
export interface ReviewTarget {
  key: string[];
  name: string;
  eligible: boolean;
  previousCode: string | null;
}
export interface ReviewTrip {
  id: number;
  startedAt: string;
  finishedAt: string | null;
  status: "completado" | "abandonado" | null;
  route: ReviewTarget;
  landmarks: ReviewTarget[];
}

function object(value: unknown): Record<string,unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) throw new Error("Objetivo de evaluación inválido.");
  return value as Record<string,unknown>;
}
function text(value: unknown): string {
  if (typeof value !== "string" || value.length === 0) throw new Error("Campo de evaluación inválido.");
  return value;
}
function nullableText(value: unknown): string | null {
  if (value === null) return null;
  return text(value);
}
function target(value: unknown, landmark: boolean): ReviewTarget {
  const row = object(value);
  const key = [text(row.nombre_estado),text(row.nombre_municipio)];
  let name: string;
  if (landmark) {
    key.push(text(row.nombre_parroquia));
    name = text(row.nombre_hito);
  } else {
    name = text(row.nombre_ruta);
  }
  key.push(name);
  if (typeof row.elegible !== "boolean") throw new Error("Elegibilidad no reconocida.");
  return {key:key,name:name,eligible:row.elegible,previousCode:nullableText(row.codigo_resena)};
}

/**
 * Adapta un recorrido devuelto por PostgreSQL sin recalcular elegibilidad.
 * @param value - Objeto JSON de fn_consultar_objetivos_evaluacion.
 * @returns Datos tipados para V06.
 */
export function toReviewTrip(value: unknown): ReviewTrip {
  const row = object(value);
  const id = row.id_recorrido;
  const status = row.estado_recorrido;
  if (typeof id !== "number" || !Number.isSafeInteger(id) || id <= 0 ||
      (status !== null && status !== "completado" && status !== "abandonado") ||
      !Array.isArray(row.hitos)) throw new Error("Recorrido inválido.");
  const landmarks: ReviewTarget[] = [];
  for (const item of row.hitos) landmarks.push(target(item,true));
  return {id:id,startedAt:text(row.fecha_hora_inicio),finishedAt:nullableText(row.fecha_hora_fin),status:status,route:target(row.ruta,false),landmarks:landmarks};
}
