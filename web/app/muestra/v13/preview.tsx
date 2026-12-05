import { notFound } from "next/navigation";
import { AppShell } from "@/components/layout/app-shell";
import { TerritoryView, territoryPath } from "@/components/views/territory/territory-view";
import type { ParentOption } from "@/components/views/territory/territory-form";
import { firstValue, parseListParams } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { samplePage } from "../sample-page";
import { territoryRows, territoryKey, findTerritory } from "../territory-preview";
import type { TerritoryRecord } from "../territory-preview";
import { TERRITORY_SAMPLE } from "./sample";
import { saveSampleTerritory, deleteSampleTerritory } from "./actions";

function name(row: TerritoryRecord): string {
  return row.parts[row.parts.length - 1];
}
function sortName(row: TerritoryRecord): string {
  return name(row);
}
export async function TerritoryPreview({ parent, searchParams }: { parent: string[]; searchParams: Promise<RawSearchParams> }) {
  if (parent.length > 2 || (parent.length > 0 && findTerritory(TERRITORY_SAMPLE, territoryKey(parent), parent.length) === null)) {
    notFound();
  }
  const raw = await searchParams;
  const params = parseListParams(raw, { sortable: ["name"], defaultSort: "name", pageSize: 10 });
  const rows = territoryRows(TERRITORY_SAMPLE, parent);
  const page = samplePage(rows, params, name, sortName);
  const options: ParentOption[] = [];
  for (const row of TERRITORY_SAMPLE) {
    if (row.parts.length === parent.length) {
      options.push({ value: territoryKey(row.parts), label: row.parts.join(" / ") });
    }
  }
  let drawer: { row: TerritoryRecord | null } | null = null;
  if (firstValue(raw.registrar) === "1") drawer = { row: null };
  const editing = findTerritory(rows, firstValue(raw.editar), parent.length + 1);
  if (editing !== null) drawer = { row: editing };
  return <AppShell role="rol_administrador" user={{ name: "Administrador de muestra", detail: "sin sesión" }}>
    <TerritoryView rootPath="/muestra/v13" basePath={territoryPath("/muestra/v13", parent)} parent={parent} rows={page.rows} total={page.total} params={params} options={options} drawer={drawer} saveAction={saveSampleTerritory} deleteAction={deleteSampleTerritory} />
  </AppShell>;
}
