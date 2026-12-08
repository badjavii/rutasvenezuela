import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { InstitutionsView } from "@/components/views/actors/institutions-view";
import type { InstitutionViewRow } from "@/components/views/actors/institution-form";
import { firstValue, parseListParams } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { samplePage } from "../../sample-page";
import { BASE_PATH, COUNTS } from "../sample";
import { INSTITUTIONS, municipalityOptions } from "./sample";
import { saveSampleInstitution, deleteSampleInstitution } from "./actions";

export const metadata: Metadata = { title: "Instituciones · Muestra" };
function searchText(row: InstitutionViewRow): string { return row.name + " " + row.rif; }
function sortValue(row: InstitutionViewRow, column: string): string {
  if (column === "level") return row.level;
  return row.name;
}
async function Preview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const params = parseListParams(raw, { sortable: ["name", "level"], defaultSort: "name", pageSize: 10 });
  const page = samplePage(INSTITUTIONS, params, searchText, sortValue);
  let drawer: { institution: InstitutionViewRow | null } | null = null;
  if (firstValue(raw.registrar) === "1") drawer = { institution: null };
  for (const row of INSTITUTIONS) {
    if (row.rif === firstValue(raw.editar)) drawer = { institution: row };
  }
  return <InstitutionsView basePath={BASE_PATH} counts={{ ...COUNTS, instituciones: INSTITUTIONS.length }} params={params} rows={page.rows} total={page.total} options={municipalityOptions()} drawer={drawer} saveAction={saveSampleInstitution} deleteAction={deleteSampleInstitution} />;
}
export default function InstitutionsPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return <AppShell role="rol_administrador" user={{ name: "Administrador de muestra", detail: "sin sesión" }}><Suspense><Preview searchParams={searchParams} /></Suspense></AppShell>;
}
