// Clases de botón del prototipo. Se usan en <button> y en <Link> para que un enlace
// con aspecto de botón no necesite otro componente.

export type ButtonVariant = "primary" | "ghost" | "danger";

const BASE =
  "inline-flex h-9 items-center justify-center gap-2 rounded-[9px] px-4 text-[13.5px] font-medium transition-colors disabled:cursor-not-allowed disabled:opacity-50";

export function buttonClass(variant: ButtonVariant): string {
  switch (variant) {
    case "primary":
      return BASE + " bg-accent text-white hover:bg-accent-2";
    case "ghost":
      return BASE + " border border-line bg-surface text-ink hover:bg-side";
    case "danger":
      return BASE + " border border-crit-line bg-surface text-crit hover:bg-crit-soft";
  }
}
