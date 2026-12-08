import { PageHeader } from "@/components/ui/page-header";
import { TabLinks } from "@/components/ui/tab-links";
import type { TabLink } from "@/components/ui/tab-links";

// V06 · Mis recorridos. Tres pestañas, cada una en su ruta: En curso y Historial
// (HU-21 y VA-2, de Sebastián) y Evaluar (HU-22, de Javier).

export type MyTripsTab = "curso" | "historial" | "evaluar";

const TABS: { id: MyTripsTab; label: string; path: string }[] = [
  { id: "curso", label: "En curso", path: "" },
  { id: "historial", label: "Historial", path: "/historial" },
  { id: "evaluar", label: "Evaluar", path: "/evaluar" },
];

export function myTripsTabHref(basePath: string, tab: MyTripsTab): string {
  for (const item of TABS) {
    if (item.id === tab) {
      return basePath + item.path;
    }
  }
  return basePath;
}

export function MyTripsHeader({ basePath, active, counts }: { basePath: string; active: MyTripsTab; counts: { active: number; history: number } }) {
  const tabs: TabLink[] = [];
  for (const item of TABS) {
    let count: number | null = null;
    if (item.id === "curso") {
      count = counts.active;
    }
    if (item.id === "historial") {
      count = counts.history;
    }
    tabs.push({ id: item.id, label: item.label, href: basePath + item.path, count: count });
  }
  return (
    <>
      <PageHeader title="Mis recorridos" />
      <div className="mt-4">
        <TabLinks tabs={tabs} active={active} label="Secciones" />
      </div>
    </>
  );
}
