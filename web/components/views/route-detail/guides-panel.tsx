import Link from "next/link";
import { buttonClass } from "@/components/ui/button";
import { EmptyState } from "@/components/ui/empty-state";
import { Icon } from "@/components/ui/icon";
import { formatBolivars, formatNumber } from "@/lib/format";
import type { FormAction } from "@/lib/form-state";
import { encodeGuideKey } from "@/lib/guide-key";
import type { GuideKey } from "@/lib/guide-key";
import { HireGuideForm } from "./hire-guide-form";
import type { HireOption } from "./hire-guide-form";

// Pestaña Guías de V04 (VA-3; también HU-28, criterio 4). Los guías adscritos a la
// ruta fija con sus idiomas, especialidades y tarifa por hora (criterio 1), y el
// formulario para contratar uno. El modelo no guarda el nombre del guía: se identifica
// por su RTN y su código de licencia.

export interface AssignedGuide {
  key: GuideKey;
  accreditation: string;
  years: number;
  languages: string[];
  specialties: string[];
  hourlyRate: number;
}

export interface GuidesPanelProps {
  basePath: string;
  routeName: string;
  guides: AssignedGuide[];
  selected: string;
  hireAction: FormAction;
}

export function guideLabel(key: GuideKey): string {
  return "RTN " + key.rtn + " · " + key.license;
}

function yearsText(years: number): string {
  if (years === 1) {
    return "1 año de trayectoria";
  }
  return formatNumber(years) + " años de trayectoria";
}

export function GuidesPanel({ basePath, routeName, guides, selected, hireAction }: GuidesPanelProps) {
  if (guides.length === 0) {
    return (
      <div className="rounded-[12px] border border-line bg-surface">
        <EmptyState title="Esta ruta no tiene guías adscritos">
          No se puede contratar un guía para {routeName} hasta que el administrador le adscriba uno.
        </EmptyState>
      </div>
    );
  }

  const options: HireOption[] = [];
  for (const guide of guides) {
    options.push({ value: encodeGuideKey(guide.key), label: guideLabel(guide.key) });
  }

  function renderGuide(guide: AssignedGuide) {
    const value = encodeGuideKey(guide.key);
    const href = basePath + "?" + new URLSearchParams({ guia: value }).toString() + "#contratar";
    return (
      <article key={value} className="grid content-start gap-3 rounded-[12px] border border-line bg-surface px-5 py-4">
        <div className="flex items-center gap-3">
          <span className="grid h-9 w-9 flex-none place-items-center rounded-full bg-accent-soft text-accent-2">
            <Icon name="users" size={16} />
          </span>
          <div className="min-w-0">
            <h3 className="num text-[14.5px] font-semibold">RTN {guide.key.rtn}</h3>
            <p className="text-[12px] text-muted">
              Licencia {guide.key.license} · {yearsText(guide.years)}
            </p>
          </div>
        </div>
        <dl className="grid grid-cols-[auto_minmax(0,1fr)] gap-x-4 gap-y-1.5 text-[13px]">
          <dt className="text-muted">Acreditación</dt>
          <dd>{guide.accreditation}</dd>
          <dt className="text-muted">Idiomas</dt>
          <dd>{guide.languages.join(", ")}</dd>
          <dt className="text-muted">Especialidades</dt>
          <dd>{guide.specialties.join(", ")}</dd>
          <dt className="text-muted">Tarifa</dt>
          <dd className="num font-semibold">{formatBolivars(guide.hourlyRate)} por hora</dd>
        </dl>
        <Link href={href} scroll={false} className={buttonClass("ghost")}>
          Contratar este guía
        </Link>
      </article>
    );
  }

  return (
    <section aria-label="Guías" className="grid items-start gap-4 lg:grid-cols-[minmax(0,1fr)_minmax(0,1fr)_minmax(0,1.1fr)]">
      {guides.map(renderGuide)}
      <HireGuideForm key={selected} action={hireAction} options={options} selected={selected} />
    </section>
  );
}
