// Lee un número escrito en formato venezolano (coma decimal, punto de miles opcional).
// Si no hay coma, el punto se toma como decimal (coordenadas copiadas de un mapa).
// Devuelve null si el texto no es un número; los rangos los valida el gestor.

const WITH_COMMA = /^-?[0-9]{1,3}(\.[0-9]{3})*(,[0-9]+)?$|^-?[0-9]+(,[0-9]+)?$/;
const WITH_POINT = /^-?[0-9]+(\.[0-9]+)?$/;

export function parseDecimal(text: string): number | null {
  const value = text.trim();
  if (value.includes(",")) {
    if (!WITH_COMMA.test(value)) {
      return null;
    }
    return Number(value.replace(/\./g, "").replace(",", "."));
  }
  if (WITH_POINT.test(value)) {
    return Number(value);
  }
  if (WITH_COMMA.test(value)) {
    return Number(value.replace(/\./g, ""));
  }
  return null;
}
