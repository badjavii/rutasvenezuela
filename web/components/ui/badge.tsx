import type { ReactNode } from "react";

// Insignias de estado del prototipo: disponible/activa (ok), en restauración o
// preliminar (warn), crítica o cancelada (crit), y neutras.
export type BadgeTone = "ok" | "warn" | "crit" | "neutral" | "line";

function toneClass(tone: BadgeTone): string {
  switch (tone) {
    case "ok":
      return "bg-accent-soft text-accent-2";
    case "warn":
      return "bg-warn-soft text-warn";
    case "crit":
      return "bg-crit-soft text-crit";
    case "neutral":
      return "bg-track text-ink-2";
    case "line":
      return "border border-line bg-surface text-ink-2";
  }
}

export function Badge({ tone, dot, children }: { tone: BadgeTone; dot?: boolean; children: ReactNode }) {
  return (
    <span className={"inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs font-medium " + toneClass(tone)}>
      {dot && <span aria-hidden="true" className="h-1.5 w-1.5 rounded-full bg-current" />}
      {children}
    </span>
  );
}
