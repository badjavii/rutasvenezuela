import type { ReactNode } from "react";

// Estado vacío de las vistas ("Sin resultados", "Esta ruta no tiene guías adscritos"…).
export function EmptyState({ title, children }: { title: string; children?: ReactNode }) {
  return (
    <div className="flex flex-col items-center gap-1 px-6 py-12 text-center">
      <h4 className="text-[15px] font-semibold text-ink">{title}</h4>
      {children && <p className="max-w-md text-[13.5px] text-muted">{children}</p>}
    </div>
  );
}
