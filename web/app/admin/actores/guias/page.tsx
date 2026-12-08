/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V18 · Actores, pestaña Guías (HU-29) con datos del gestor.
 */
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import type { PickerOption } from "@/components/forms/multi-picker";
import { AppShell } from "@/components/layout/app-shell";
import { GuidesView } from "@/components/views/actors/actors-views";
import type { GuideRow } from "@/components/views/actors/actors-views";
import type { GuideDraft } from "@/components/views/actors/guide-form";
import { decodeGuideKey } from "@/lib/guide-key";
import { deleteGuideAction, saveGuideAction } from "@/server/actions/guides-admin";
import { requireViewSession } from "@/server/authenticated-view";
import { listPage } from "@/server/list-page";
import { firstValue, parseListParams } from "@/server/lists";
import type { ListConfig, RawSearchParams } from "@/server/lists";
import { loadGuide, loadGuides } from "@/server/repositories/guides";
import { loadMunicipalityOptions } from "@/server/territory-catalog";

export const metadata: Metadata = { title: "Guías · RutasVenezuela" };

const GUIDE_LIST: ListConfig = { sortable: ["rtn", "licencia", "tarifa"], defaultSort: "rtn", pageSize: 10 };

function guideText(row: GuideRow): string {
  return row.key.rtn + " " + row.key.license;
}

function guideSort(row: GuideRow, column: string): string | number {
  if (column === "licencia") {
    return row.key.license;
  }
  if (column === "tarifa") {
    return row.hourlyRate;
  }
  return row.key.rtn;
}

async function Content({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const session = await requireViewSession(["rol_administrador"]);
  const raw = await searchParams;
  const params = parseListParams(raw, GUIDE_LIST);
  const guides = await loadGuides(session);
  let drawer: { guide: GuideDraft | null } | null = null;
  if (firstValue(raw.registrar) === "1") {
    drawer = { guide: null };
  }
  const editing = firstValue(raw.editar);
  if (editing !== "") {
    const key = decodeGuideKey(editing);
    let guide: GuideDraft | null = null;
    if (key !== null) {
      guide = await loadGuide(session, key);
    }
    if (guide === null) {
      notFound();
    }
    drawer = { guide: guide };
  }
  // Los municipios solo hacen falta con el formulario abierto.
  let municipalities: PickerOption[] = [];
  if (drawer !== null) {
    municipalities = await loadMunicipalityOptions(session);
  }
  const page = listPage(guides, params, guideText, guideSort);
  return (
    <AppShell role={session.role} user={{ name: "Cuenta " + session.accountId }}>
      <GuidesView
        basePath="/admin/actores"
        counts={{ guias: guides.length }}
        params={params}
        rows={page.rows}
        total={page.total}
        drawer={drawer}
        municipalities={municipalities}
        saveAction={saveGuideAction}
        deleteAction={deleteGuideAction}
      />
    </AppShell>
  );
}

export default function GuidesPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <Content searchParams={searchParams} />
    </Suspense>
  );
}
