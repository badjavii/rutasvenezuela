import type { Metadata } from "next";
import { Suspense } from "react";
import type { SequenceItem } from "@/components/forms/sequence-editor";
import { AppShell } from "@/components/layout/app-shell";
import { MyRoutes } from "@/components/views/my-routes/my-routes";
import type { MyRouteSummary } from "@/components/views/my-routes/my-routes";
import type { DynamicRouteDraft } from "@/components/views/my-routes/route-editor";
import { encodeLandmarkKey } from "@/lib/landmark-key";
import type { LandmarkKey } from "@/lib/landmark-key";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { deleteSampleRoute, saveSampleRoute } from "./actions";

// Muestra de V07 con datos de ejemplo. Guardar con el nombre «Caracas de los techos
// rojos» o con menos de dos hitos muestra los errores (HU-25.1, criterios 2 y 4);
// eliminar «Murales de Catia» muestra el bloqueo por recorridos (HU-25.4, criterio 3).

export const metadata: Metadata = { title: "Mis rutas · Muestra" };

function landmark(key: LandmarkKey): SequenceItem {
  return { value: encodeLandmarkKey(key), label: key.name, detail: key.parish + " · " + key.municipality };
}

const CATEDRAL = landmark({ state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Catedral de Caracas" });
const SAN_FRANCISCO = landmark({ state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Iglesia de San Francisco" });
const SANTA_CAPILLA = landmark({ state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Iglesia de Santa Capilla" });

const LANDMARKS: SequenceItem[] = [
  CATEDRAL,
  SAN_FRANCISCO,
  SANTA_CAPILLA,
  landmark({ state: "Distrito Capital", municipality: "Libertador", parish: "Catedral", name: "Casa Natal del Libertador" }),
  landmark({ state: "Distrito Capital", municipality: "Libertador", parish: "Altagracia", name: "Panteón Nacional" }),
  landmark({ state: "Distrito Capital", municipality: "Libertador", parish: "Sucre", name: "Bulevar de Catia" }),
  landmark({ state: "Miranda", municipality: "Sucre", parish: "Leoncio Martínez", name: "Parque del Este" }),
  landmark({ state: "Miranda", municipality: "Chacao", parish: "Chacao", name: "Plaza Altamira" }),
];

const ROUTES: MyRouteSummary[] = [
  { key: { state: "Distrito Capital", municipality: "Libertador", name: "Murales de Catia" }, visibility: "pública", landmarks: 5, journeys: 12 },
  { key: { state: "Miranda", municipality: "Sucre", name: "Domingo en el Parque del Este" }, visibility: "privada", landmarks: 3, journeys: 3 },
  { key: { state: "Miranda", municipality: "Chacao", name: "Cafés de La Castellana" }, visibility: "privada", landmarks: 4, journeys: 0 },
];

const MURALES: DynamicRouteDraft = {
  key: ROUTES[0].key,
  landmarks: [LANDMARKS[5], CATEDRAL, SAN_FRANCISCO],
  transport: "transporte público",
  visibility: "pública",
  durationMinutes: 150,
  bestStart: "09:00",
  difficulty: "Media",
};

// nivel_dificultad aún no tiene CHECK: los valores los acuerda el equipo.
const DIFFICULTIES = ["Baja", "Media", "Alta"];

async function MyRoutesPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  let editing: DynamicRouteDraft | null = null;
  if (firstValue(raw.ruta) === MURALES.key.name) {
    editing = MURALES;
  }
  return (
    <MyRoutes
      basePath="/muestra/v07"
      routes={ROUTES}
      editing={editing}
      landmarkOptions={LANDMARKS}
      difficulties={DIFFICULTIES}
      saveAction={saveSampleRoute}
      deleteAction={deleteSampleRoute}
    />
  );
}

export default function MyRoutesPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <AppShell role="rol_visitante" user={{ name: "Visitante de muestra", detail: "sin sesión" }}>
      <Suspense>
        <MyRoutesPreview searchParams={searchParams} />
      </Suspense>
    </AppShell>
  );
}
