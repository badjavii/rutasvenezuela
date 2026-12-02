import { classNames } from "@/lib/class-names";

// Marca de un paso de la secuencia: círculo lleno para un hito, cuadro para una
// parada. Una parada no disponible (vía con cierre total) va punteada.

export type StepKind = "hito" | "parada";
export type StepTone = "normal" | "off" | "crit";

export function StepNode({ kind, order, tone }: { kind: StepKind; order: number; tone: StepTone }) {
  return (
    <span
      aria-hidden="true"
      className={classNames(
        "num grid h-6 w-6 flex-none place-items-center text-[11px] font-semibold",
        kind === "hito" && "rounded-full bg-ink text-white",
        kind === "parada" && "rounded-md border-[1.8px] bg-surface",
        kind === "parada" && tone === "normal" && "border-ink text-ink",
        kind === "parada" && tone === "off" && "border-dashed border-faint bg-paper text-faint",
        kind === "parada" && tone === "crit" && "border-crit text-crit",
      )}
    >
      {order}
    </span>
  );
}
