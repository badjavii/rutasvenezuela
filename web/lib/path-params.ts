/**
 * @file path-params.ts
 * @author Sebastián Armas
 * @brief Decodificación de los segmentos dinámicos de la URL.
 */
// Next entrega los parámetros dinámicos tal como vienen en la URL, con los acentos y los
// espacios codificados («Falc%C3%B3n»). Las claves del modelo se comparan ya decodificadas
// y cada parte mide como máximo 100 caracteres (VARCHAR(100)).

const MAX_LENGTH = 100;

/**
 * Decodifica cada segmento y comprueba que no quede vacío ni pase de 100 caracteres.
 * @returns Los segmentos decodificados, o null si alguno está mal codificado o fuera de rango.
 */
export function decodePathSegments(segments: string[]): string[] | null {
  const decoded: string[] = [];
  for (const segment of segments) {
    let value: string;
    try {
      value = decodeURIComponent(segment);
    } catch {
      return null;
    }
    if (value.length === 0 || value.length > MAX_LENGTH) {
      return null;
    }
    decoded.push(value);
  }
  return decoded;
}
