"use client";

import type { ChangeEvent } from "react";
import type { ExploreOrder } from "@/server/routes/explore-filters";

// Orden de los resultados. Pertenece al formulario de búsqueda (atributo form) y lo
// envía al cambiar, para no repetir la búsqueda a mano.

export function OrderSelect({ form, order }: { form: string; order: ExploreOrder }) {
  function handleChange(event: ChangeEvent<HTMLSelectElement>): void {
    const owner = event.currentTarget.form;
    if (owner !== null) {
      owner.requestSubmit();
    }
  }

  return (
    <label className="flex items-center gap-2 text-[13px] text-muted">
      Ordenar
      <select
        form={form}
        name="orden"
        defaultValue={order}
        onChange={handleChange}
        className="h-9 rounded-[9px] border border-line bg-surface px-2.5 text-[13.5px] text-ink"
      >
        <option value="calificacion">Mejor calificadas</option>
        <option value="duracion">Menor duración</option>
        <option value="dificultad">Menor dificultad</option>
      </select>
    </label>
  );
}
