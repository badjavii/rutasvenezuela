import type { ReactNode } from "react";

// Aviso en línea. El tono "crit" muestra los errores del gestor tal como llegan
// (los contratos piden no reinterpretarlos).
export type CalloutTone = "info" | "warn" | "crit" | "ok";

function toneClass(tone: CalloutTone): string {
  switch (tone) {
    case "info":
      return "border-line bg-side text-ink-2";
    case "warn":
      return "border-warn-line bg-warn-soft text-warn";
    case "crit":
      return "border-crit-line bg-crit-soft text-crit";
    case "ok":
      return "border-accent-line bg-accent-soft text-accent-2";
  }
}

export function Callout({ tone, title, children }: { tone: CalloutTone; title?: string; children: ReactNode }) {
  let role: "alert" | "status" = "status";
  if (tone === "crit") {
    role = "alert";
  }
  return (
    <div role={role} className={"rounded-[10px] border px-4 py-3 text-[13.5px] leading-relaxed " + toneClass(tone)}>
      {title && <b className="font-semibold">{title} </b>}
      {children}
    </div>
  );
}
