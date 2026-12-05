/**
 * @file key-parts.ts
 * @brief Codificación y validación de claves compuestas.
 */
// Claves compuestas del modelo en los formularios: viajan como arreglo JSON de textos,
// para que ningún carácter de un nombre se confunda con un separador. Al leerlas se
// exige la cantidad exacta de partes y el largo máximo de su columna.

function parseJson(value: string): unknown {
  try {
    return JSON.parse(value);
  } catch {
    return null;
  }
}

/**
 * Codifica una clave compuesta como arreglo JSON sin separadores ambiguos.
 */
export function encodeKeyParts(parts: string[]): string {
  return JSON.stringify(parts);
}

/**
 * Decodifica una clave compuesta y comprueba cantidad y longitud de sus partes.
 */
export function decodeKeyParts(value: string, maxLengths: number[]): string[] | null {
  const parsed = parseJson(value);
  if (!Array.isArray(parsed) || parsed.length !== maxLengths.length) {
    return null;
  }
  const parts: string[] = [];
  for (let index = 0; index < parsed.length; index += 1) {
    const part: unknown = parsed[index];
    if (typeof part !== "string" || part.length === 0 || part.length > maxLengths[index]) {
      return null;
    }
    parts.push(part);
  }
  return parts;
}
