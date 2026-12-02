"use client";

import { useActionState } from "react";
import { FormResult } from "@/components/forms/form-feedback";
import { Badge } from "@/components/ui/badge";
import { buttonClass } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { classNames } from "@/lib/class-names";
import { formatTime } from "@/lib/format";
import { INITIAL_FORM_STATE } from "@/lib/form-state";
import type { FormAction } from "@/lib/form-state";
import { encodeLandmarkKey } from "@/lib/landmark-key";
import type { LandmarkKey } from "@/lib/landmark-key";
import { ElapsedClock } from "./elapsed-clock";

// Recorrido en curso (HU-21, criterios 3 y 4). Cada hito de la ruta, en orden: los
// que ya pasó con su hora y los pendientes con «Pasé por aquí», que registra el paso
// con la hora del gestor. Terminar guarda el fin y el estado; el gestor rechaza
// «completado» si falta algún hito (RR-115) y pone la hora de fin (RR-113).

export interface TripLandmark {
  key: LandmarkKey;
  order: number;
  name: string;
  passedAt: string | null;
}

export interface TripProgressProps {
  id: number;
  routeName: string;
  startedAt: string;
  elapsedSeconds: number;
  landmarks: TripLandmark[];
  passAction: FormAction;
  finishAction: FormAction;
}

function role(index: number, total: number, order: number): string {
  if (index === 0) {
    return "Origen";
  }
  if (index === total - 1) {
    return "Destino";
  }
  return "Paso " + order;
}

export function TripProgress(props: TripProgressProps) {
  const [passState, passFormAction, passing] = useActionState(props.passAction, INITIAL_FORM_STATE);
  const [finishState, finishFormAction, finishing] = useActionState(props.finishAction, INITIAL_FORM_STATE);
  const passForm = "paso-" + props.id;

  // El último hito con paso registrado es donde está el visitante.
  let current = -1;
  for (let index = 0; index < props.landmarks.length; index++) {
    if (props.landmarks[index].passedAt !== null) {
      current = index;
    }
  }

  function renderLandmark(landmark: TripLandmark, index: number) {
    const passed = landmark.passedAt !== null;
    let detail = role(index, props.landmarks.length, landmark.order);
    if (index === current) {
      detail = detail + " · estás aquí";
    }
    return (
      <li key={landmark.order} className="flex items-center gap-3 border-b border-line-2 py-2.5 last:border-b-0">
        <span
          aria-hidden="true"
          className={classNames(
            "grid h-6 w-6 flex-none place-items-center rounded-full text-[11px] font-semibold",
            passed && index !== current && "bg-accent-soft text-accent-2",
            index === current && "bg-accent text-white",
            !passed && "num border border-line bg-surface text-muted",
          )}
        >
          {passed && index !== current && <Icon name="check" size={13} />}
          {index === current && <Icon name="walk" size={13} />}
          {!passed && landmark.order}
        </span>
        <div className="min-w-0 flex-1">
          <p className={classNames("truncate text-[13.5px] font-medium", passed && "text-ink", !passed && "text-ink-2")}>{landmark.name}</p>
          <p className="text-[12px] text-muted">{detail}</p>
        </div>
        {passed && landmark.passedAt !== null && <span className="num text-[12.5px] text-muted">{formatTime(landmark.passedAt.slice(11, 16))}</span>}
        {!passed && (
          <button
            type="submit"
            form={passForm}
            name="hito"
            value={encodeLandmarkKey(landmark.key)}
            disabled={passing}
            className={buttonClass("ghost")}
            aria-label={"Pasé por " + landmark.name}
          >
            Pasé por aquí
          </button>
        )}
      </li>
    );
  }

  return (
    <article className="overflow-hidden rounded-[12px] border border-line bg-surface">
      <header className="flex flex-wrap items-start justify-between gap-3 border-b border-line-2 px-5 py-4">
        <div className="grid gap-1">
          <div>
            <Badge tone="ok" dot>
              En curso
            </Badge>
          </div>
          <h3 className="text-[16px] font-semibold text-ink">{props.routeName}</h3>
          <p className="text-[12.5px] text-muted">
            <span className="num">n.º {props.id}</span> · inició a las {formatTime(props.startedAt.slice(11, 16))}
          </p>
        </div>
        <div className="grid justify-items-end">
          <span className="text-[12px] text-muted">Tiempo transcurrido</span>
          <ElapsedClock initialSeconds={props.elapsedSeconds} />
        </div>
      </header>
      <div className="px-5 pt-3">
        <p className="text-[12.5px] text-muted">Hitos de la ruta. Marca cada uno cuando pases por él; la hora la registra el sistema.</p>
        <form id={passForm} action={passFormAction}>
          <input type="hidden" name="recorrido" value={props.id} />
        </form>
        <ol className="mt-1">{props.landmarks.map(renderLandmark)}</ol>
        <div className="pb-3">
          <FormResult state={passState} />
        </div>
      </div>
      <form action={finishFormAction} className="grid gap-3 border-t border-line-2 bg-paper px-5 py-4">
        <input type="hidden" name="recorrido" value={props.id} />
        <div className="flex flex-wrap items-center justify-between gap-3">
          <p className="flex max-w-[46ch] items-start gap-2 text-[12.5px] text-muted">
            <Icon name="info" size={15} />
            Al terminar se guarda la hora de fin con el estado completado o abandonado. Completado pide haber pasado por todos los hitos.
          </p>
          <div className="flex gap-2">
            <button type="submit" name="estado" value="abandonado" disabled={finishing} className={buttonClass("ghost")}>
              Abandonar
            </button>
            <button type="submit" name="estado" value="completado" disabled={finishing} className={buttonClass("primary")}>
              <Icon name="check" size={16} />
              Terminar recorrido
            </button>
          </div>
        </div>
        <FormResult state={finishState} />
      </form>
    </article>
  );
}
