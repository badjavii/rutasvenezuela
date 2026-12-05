/**
 * @file form-feedback.tsx
 * @brief Mensajes de campo y resultado de las acciones de formulario.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */
import { Callout } from "@/components/ui/callout";
import type { FormState } from "@/lib/form-state";

// Mensajes de un formulario: el error de un campo debajo del campo y el resultado
// general arriba de los botones.

/**
 * Muestra un error de campo cuando existe.
 */
export function FieldError({ id, message }: { id: string; message: string }) {
  if (message === "") {
    return null;
  }
  return (
    <span id={id} className="text-[12.5px] text-crit">
      {message}
    </span>
  );
}

/**
 * Representa el resultado devuelto por una acción.
 */
export function FormResult({ state }: { state: FormState }) {
  if (state.message === "") {
    return null;
  }
  if (state.status === "ok") {
    return <Callout tone="ok">{state.message}</Callout>;
  }
  return <Callout tone="crit">{state.message}</Callout>;
}
