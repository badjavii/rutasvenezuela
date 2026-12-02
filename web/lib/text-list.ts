// Agregar un valor a una lista de texto libre de un formulario (idiomas y
// especialidades del guía, HU-29.1). Cada valor termina como una fila con clave
// primaria, así que no se repite (sin distinguir mayúsculas), y cabe en su columna.

export interface TextListResult {
  list: string[];
  error: string;
}

export function addListItem(list: string[], value: string, maxLength: number): TextListResult {
  const clean = value.trim().replace(/\s+/g, " ");
  if (clean === "") {
    return { list, error: "" };
  }
  if (clean.length > maxLength) {
    return { list, error: "Escribe como máximo " + maxLength + " caracteres." };
  }
  const lower = clean.toLocaleLowerCase("es");
  for (const item of list) {
    if (item.toLocaleLowerCase("es") === lower) {
      return { list, error: "«" + clean + "» ya está en la lista." };
    }
  }
  return { list: [...list, clean], error: "" };
}
