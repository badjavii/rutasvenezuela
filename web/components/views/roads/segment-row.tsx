"use client";

import { useActionState } from "react";
import { ConfirmDelete } from "@/components/forms/confirm-delete";
import { FormResult } from "@/components/forms/form-feedback";
import { MultiPicker } from "@/components/forms/multi-picker";
import type { PickerOption } from "@/components/forms/multi-picker";
import { buttonClass } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { INITIAL_FORM_STATE, submittedListOr } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";
import { encodeSegmentKey } from "@/lib/segment-key";
import type { RoadKey } from "@/lib/segment-key";

// Un tramo de la vía (HU-35): desniveles, escalinatas y sus conexiones con otros
// tramos, también de otras vías. Se guarda todo junto. Un tramo no se conecta consigo
// mismo (RR-103) y no se elimina si tiene incidencias, paradas o hitos: lo decide el
// gestor; la fila solo avisa cuando la consulta ya lo sabe.

export interface SegmentData {
  number: number;
  hasSlope: boolean;
  hasStairs: boolean;
  connections: PickerOption[];
  blockedReason: string | null;
}

export interface SegmentRowProps {
  road: RoadKey;
  segment: SegmentData;
  connectionOptions: PickerOption[];
  saveAction: FormAction;
  deleteAction: FormAction;
}

export function SegmentRow({ road, segment, connectionOptions, saveAction, deleteAction }: SegmentRowProps) {
  const [state, formAction, pending] = useActionState(saveAction, INITIAL_FORM_STATE);
  const key = encodeSegmentKey({ road: road, number: segment.number });

  // Tras un error, las casillas muestran lo que se envió (React reinicia el formulario).
  const storedSlope: string[] = [];
  if (segment.hasSlope) {
    storedSlope.push("si");
  }
  const storedStairs: string[] = [];
  if (segment.hasStairs) {
    storedStairs.push("si");
  }

  const others: PickerOption[] = [];
  for (const option of connectionOptions) {
    if (option.value !== key) {
      others.push(option);
    }
  }

  return (
    <li className="grid gap-3 border-b border-line-2 px-5 py-4 last:border-b-0">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <b className="text-[14px] font-semibold">Tramo {segment.number}</b>
        <div className="flex items-center gap-2">
          <button type="submit" form={"tramo-" + segment.number} disabled={pending} className={buttonClass("ghost")}>
            Guardar tramo
          </button>
          {segment.blockedReason === null && (
            <ConfirmDelete
              itemLabel={road.name + " · tramo " + segment.number}
              description="Se elimina el tramo con sus conexiones."
              action={deleteAction}
              fields={{ tramo: key }}
            />
          )}
          {segment.blockedReason !== null && (
            <span title={segment.blockedReason} className="grid h-8 w-8 cursor-not-allowed place-items-center rounded-lg text-faint">
              <Icon name="trash" size={16} />
              <span className="sr-only">No se puede eliminar: {segment.blockedReason}</span>
            </span>
          )}
        </div>
      </div>
      <form id={"tramo-" + segment.number} action={formAction} className="grid gap-3">
        <input type="hidden" name="tramo" value={key} />
        <div className="flex flex-wrap gap-x-5 gap-y-2 text-[13.5px]">
          <label className="flex items-center gap-2">
            <input type="checkbox" name="desnivel" value="si" defaultChecked={submittedListOr(state, "desnivel", storedSlope).includes("si")} className="h-4 w-4 accent-accent" />
            Desniveles
          </label>
          <label className="flex items-center gap-2">
            <input type="checkbox" name="escalinata" value="si" defaultChecked={submittedListOr(state, "escalinata", storedStairs).includes("si")} className="h-4 w-4 accent-accent" />
            Escalinatas
          </label>
        </div>
        <MultiPicker
          name="conexion"
          label="Conexiones"
          initial={segment.connections}
          options={others}
          placeholder="Conectar con otro tramo…"
          emptyText="Sin conexiones."
        />
        <FormResult state={state} />
      </form>
    </li>
  );
}
