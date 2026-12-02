import type { Metadata } from "next";
import { Suspense } from "react";
import { AppShell } from "@/components/layout/app-shell";
import { GuidesView } from "@/components/views/actors/actors-views";
import type { GuideRow } from "@/components/views/actors/actors-views";
import type { GuideDraft } from "@/components/views/actors/guide-form";
import { decodeGuideKey, encodeGuideKey } from "@/lib/guide-key";
import { firstValue, parseListParams } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { samplePage } from "../../sample-page";
import { deleteSampleGuide, saveSampleGuide } from "../actions";
import { BASE_PATH, COUNTS, GUIDES, GUIDE_LIST, MUNICIPALITIES, guideDraft } from "../sample";

// Muestra de V18, pestaña Guías (HU-29.1 a HU-29.4). Registrar RTN 0187-2214 con
// licencia LIC-DC-5530 muestra el rechazo por combinación repetida; los guías con
// rutas, experiencias, contrataciones o credenciales validadas no ofrecen eliminar.

export const metadata: Metadata = { title: "Guías · Muestra" };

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

function findDraft(value: string): GuideDraft | null {
  const key = decodeGuideKey(value);
  if (key === null) {
    return null;
  }
  for (const row of GUIDES) {
    if (encodeGuideKey(row.key) === encodeGuideKey(key)) {
      return guideDraft(row);
    }
  }
  return null;
}

async function GuidesPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const params = parseListParams(raw, GUIDE_LIST);
  const page = samplePage(GUIDES, params, guideText, guideSort);
  let drawer: { guide: GuideDraft | null } | null = null;
  if (firstValue(raw.registrar) === "1") {
    drawer = { guide: null };
  }
  const editing = findDraft(firstValue(raw.editar));
  if (editing !== null) {
    drawer = { guide: editing };
  }
  return (
    <GuidesView
      basePath={BASE_PATH}
      counts={COUNTS}
      params={params}
      rows={page.rows}
      total={page.total}
      drawer={drawer}
      municipalities={MUNICIPALITIES}
      saveAction={saveSampleGuide}
      deleteAction={deleteSampleGuide}
    />
  );
}

export default function GuidesPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <AppShell role="rol_administrador" user={{ name: "Administrador de muestra", detail: "sin sesión" }}>
      <Suspense>
        <GuidesPreview searchParams={searchParams} />
      </Suspense>
    </AppShell>
  );
}
