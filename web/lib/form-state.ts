// Respuesta de una server action a su formulario (useActionState). Los mensajes de
// error vienen del gestor (contratos por capa): la aplicación no inventa reglas, solo
// dice en qué campo mostrar cada rechazo. Ante un error devuelve también lo que se
// envió (values): React 19 reinicia el formulario después de la acción y así no se
// pierde lo escrito.

export interface FormState {
  status: "idle" | "error" | "ok";
  message: string;
  fieldErrors: Record<string, string>;
  values?: Record<string, string>;
}

export type FormAction = (state: FormState, formData: FormData) => Promise<FormState>;

export const INITIAL_FORM_STATE: FormState = { status: "idle", message: "", fieldErrors: {} };

export function fieldError(state: FormState, field: string): string {
  const message = state.fieldErrors[field];
  if (message === undefined) {
    return "";
  }
  return message;
}

// Valor inicial de un campo: lo último que se envió si la acción lo devolvió, o el
// valor guardado.
export function submittedOr(state: FormState, field: string, stored: string): string {
  if (state.values === undefined) {
    return stored;
  }
  const value = state.values[field];
  if (value === undefined) {
    return stored;
  }
  return value;
}

// Copia los campos de texto de un formulario para devolverlos con un error.
export function submittedValues(formData: FormData, fields: string[]): Record<string, string> {
  const values: Record<string, string> = {};
  for (const field of fields) {
    const value = formData.get(field);
    if (typeof value === "string") {
      values[field] = value;
    }
  }
  return values;
}
