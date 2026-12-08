import type { ReactNode } from "react";

// Encabezado de cada vista: título, descripción y la acción principal a la derecha.
export function PageHeader({ title, description, action }: { title: string; description?: ReactNode; action?: ReactNode }) {
  return (
    <header className="flex flex-wrap items-start justify-between gap-4">
      <div className="min-w-0">
        <h1 className="text-[26px] font-semibold tracking-tight text-ink">{title}</h1>
        {description && <p className="mt-1 max-w-3xl text-[14px] text-muted">{description}</p>}
      </div>
      {action}
    </header>
  );
}
