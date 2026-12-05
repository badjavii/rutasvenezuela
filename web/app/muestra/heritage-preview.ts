/**
 * @file heritage-preview.ts
 * @author Javier Otero
 * @brief Ayudantes de estados simulados para patrimonio e incidencias.
 * @note Solo desarrollo. La base de datos conserva las reglas de negocio.
 */

/** @brief Distingue un cambio de clave de un duplicado de otro registro. */
export function catalogConflict(keys: string[], next: string, previous: string): boolean {
  return next !== previous && keys.includes(next);
}

/** @brief Representa RR-84: un hito o uno o más tramos, no ambos. */
export function incidentTargetError(landmark: string, segments: string[]): string {
  if ((landmark !== "") === (segments.length > 0)) {
    return "Selecciona un hito o uno o varios tramos, no ambos.";
  }
  return "";
}

/**
 * Representa los estados de los formularios de gestión.
 * @param status - Estado de ejemplo de la incidencia.
 * @param operation - Acción solicitada.
 * @param competent - Competencia simulada de la muestra.
 */
export function incidentActionError(status: string, operation: string, competent: boolean): string {
  if (!competent) return "El funcionario no tiene competencia sobre el municipio afectado.";
  if (operation === "verificar" && status === "preliminar") return "";
  if (operation === "prorrogar" && ["activa","vencida"].includes(status)) return "";
  if (operation === "cerrar" && status === "activa") return "";
  return "La operación no corresponde al estado de la incidencia.";
}

/** @brief Representa una nueva fecha posterior y una justificación no vacía. */
export function extensionError(limit: string, next: string, reason: string): string {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(next) || next <= limit) {
    return "La nueva fecha debe ser posterior al plazo vigente.";
  }
  if (reason.trim() === "") return "La prórroga requiere una justificación.";
  return "";
}
