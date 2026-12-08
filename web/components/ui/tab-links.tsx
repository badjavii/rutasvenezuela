import Link from "next/link";
import { Icon } from "@/components/ui/icon";
import type { IconName } from "@/components/ui/icon";
import { classNames } from "@/lib/class-names";
import { formatNumber } from "@/lib/format";

// Pestañas como enlaces: cada pestaña es una ruta propia, así sus filtros y su
// paginación viven en la URL sin pisarse. En móvil la fila se desplaza de lado.

export interface TabLink {
  id: string;
  label: string;
  href: string;
  count?: number | null;
  icon?: IconName;
}

export function TabLinks({ tabs, active, label }: { tabs: TabLink[]; active: string; label: string }) {
  function renderTab(tab: TabLink) {
    const current = tab.id === active;
    let ariaCurrent: "page" | undefined = undefined;
    if (current) {
      ariaCurrent = "page";
    }
    return (
      <Link
        key={tab.id}
        href={tab.href}
        scroll={false}
        aria-current={ariaCurrent}
        className={classNames(
          "inline-flex flex-none items-center gap-1.5 whitespace-nowrap border-b-2 px-1 pb-2.5 text-[13.5px] font-medium",
          current && "border-ink text-ink",
          !current && "border-transparent text-muted hover:text-ink",
        )}
      >
        {tab.icon !== undefined && <Icon name={tab.icon} size={15} />}
        {tab.label}
        {tab.count !== undefined && tab.count !== null && (
          <span className="num rounded-full bg-track px-1.5 text-[11px] text-ink-2">{formatNumber(tab.count)}</span>
        )}
      </Link>
    );
  }
  return (
    <nav aria-label={label} className="flex gap-5 overflow-x-auto shadow-[inset_0_-1px_0_var(--color-line)]">
      {tabs.map(renderTab)}
    </nav>
  );
}
