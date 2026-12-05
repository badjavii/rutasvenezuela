import type { Metadata } from "next";
import { Suspense } from "react";
import type { PickerOption } from "@/components/forms/multi-picker";
import type { SequenceItem } from "@/components/forms/sequence-editor";
import { AppShell } from "@/components/layout/app-shell";
import { FixedRoutes } from "@/components/views/fixed-routes/fixed-routes";
import type { FixedRouteSummary } from "@/components/views/fixed-routes/fixed-routes";
import type { FixedRouteDraft } from "@/components/views/fixed-routes/fixed-route-editor";
import { encodeGuideKey } from "@/lib/guide-key";
import { encodeRouteElement } from "@/lib/route-element";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { deleteSampleFixedRoute, saveSampleFixedRoute } from "./actions";

// Muestra de V17 con datos de ejemplo. Guardar con el nombre «Paseo Los Próceres» o
// con una parada al final muestra los errores (HU-17.1, criterios 2 y 5); eliminar la
// «Ruta Fundacional de Caracas» muestra el bloqueo por historial (HU-17.4).

export const metadata: Metadata = { title: "Rutas fijas · Muestra" };

function hito(parish: string, name: string): SequenceItem {
  const landmark = { state: "Distrito Capital", municipality: "Libertador", parish: parish, name: name };
  return { value: encodeRouteElement({ kind: "hito", landmark: landmark }), label: name, detail: parish + " · Libertador", kind: "Hito" };
}

function parada(code: string, name: string): SequenceItem {
  return { value: encodeRouteElement({ kind: "parada", terminalCode: code }), label: name, detail: code, kind: "Parada" };
}

function guide(rtn: string, license: string, languages: string): PickerOption {
  return { value: encodeGuideKey({ rtn: rtn, license: license }), label: "RTN " + rtn, detail: license + " · " + languages };
}

const PLAZA = hito("Catedral", "Plaza Bolívar");
const CAPITOLIO = parada("MET-L1-CAP", "Estación Capitolio");
const CATEDRAL = hito("Catedral", "Catedral de Caracas");
const CASA_NATAL = hito("Catedral", "Casa Natal del Libertador");
const LA_HOYADA = parada("MET-L1-LHO", "Estación La Hoyada");
const BARALT = parada("BUS-BAR-01", "Parada Av. Baralt");
const URDANETA = parada("BUS-URD-03", "Parada Av. Urdaneta");
const PANTEON = hito("Altagracia", "Panteón Nacional");

const ELEMENTS: SequenceItem[] = [PLAZA, CAPITOLIO, CATEDRAL, CASA_NATAL, LA_HOYADA, BARALT, URDANETA, PANTEON, hito("San Juan", "Teatro Municipal")];

const GUIDE_A = guide("0187-2214", "LIC-DC-5530", "español, inglés");
const GUIDE_B = guide("0233-9051", "LIC-DC-6102", "español, italiano");
const GUIDES: PickerOption[] = [GUIDE_A, GUIDE_B, guide("0302-1188", "LIC-MI-0471", "español"), guide("0145-7720", "LIC-MI-0933", "español, portugués")];

const ROUTES: FixedRouteSummary[] = [
  { key: { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional de Caracas" }, steps: 8, guides: 2 },
  { key: { state: "Distrito Capital", municipality: "Libertador", name: "Paseo Los Próceres" }, steps: 6, guides: 1 },
  { key: { state: "Miranda", municipality: "Chacao", name: "Ruta del Ávila: Sabas Nieves" }, steps: 4, guides: 3 },
  { key: { state: "Miranda", municipality: "Brión", name: "Ruta del Cacao" }, steps: 7, guides: 1 },
  { key: { state: "Miranda", municipality: "Sucre", name: "Petare colonial" }, steps: 5, guides: 0 },
];

const FUNDACIONAL: FixedRouteDraft = {
  key: ROUTES[0].key,
  elements: [PLAZA, CAPITOLIO, CATEDRAL, CASA_NATAL, LA_HOYADA, BARALT, URDANETA, PANTEON],
  durationMinutes: 200,
  bestStart: "08:00",
  difficulty: "baja",
  guides: [GUIDE_A, GUIDE_B],
};

// Valores de ck_ruta_turistica_nivel_dificultad; el editor los muestra con mayúscula inicial.
const DIFFICULTIES = ["baja", "media", "alta"];

function matches(route: FixedRouteSummary, query: string): boolean {
  return route.key.name.toLowerCase().includes(query.toLowerCase());
}

async function FixedRoutesPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const query = firstValue(raw.q).trim().slice(0, 100);
  function filter(route: FixedRouteSummary): boolean {
    return matches(route, query);
  }
  let editing: FixedRouteDraft | null = null;
  if (firstValue(raw.ruta) === FUNDACIONAL.key.name) {
    editing = FUNDACIONAL;
  }
  return (
    <FixedRoutes
      basePath="/muestra/v17"
      query={query}
      routes={ROUTES.filter(filter)}
      editing={editing}
      elementOptions={ELEMENTS}
      guideOptions={GUIDES}
      difficulties={DIFFICULTIES}
      saveAction={saveSampleFixedRoute}
      deleteAction={deleteSampleFixedRoute}
    />
  );
}

export default function FixedRoutesPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <AppShell role="rol_administrador" user={{ name: "Administrador de muestra", detail: "sin sesión" }}>
      <Suspense>
        <FixedRoutesPreview searchParams={searchParams} />
      </Suspense>
    </AppShell>
  );
}
