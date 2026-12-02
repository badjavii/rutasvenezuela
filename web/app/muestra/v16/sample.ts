import type { PickerOption } from "@/components/forms/multi-picker";
import type { RoadDraft } from "@/components/views/roads/road-form";
import type { RoadRow, StopRow } from "@/components/views/roads/roads-views";
import type { SegmentData } from "@/components/views/roads/segment-row";
import type { RoadSegments, StopDraft } from "@/components/views/roads/stop-form";
import { encodeLandmarkKey } from "@/lib/landmark-key";
import { encodeSegmentKey, segmentLabel } from "@/lib/segment-key";
import type { RoadKey } from "@/lib/segment-key";
import type { TerritoryOption } from "@/lib/territory";
import type { ListConfig, ListParams } from "@/server/lists";

// Datos de ejemplo de V16, solo para /muestra. Las vistas reales los piden al gestor,
// que filtra, ordena y pagina.

function road(name: string): RoadKey {
  return { state: "Distrito Capital", municipality: "Libertador", name: name };
}

export const URDANETA = road("Av. Urdaneta");
export const BARALT = road("Av. Baralt");
const SABANA_GRANDE = road("Bulevar de Sabana Grande");
const CALVARIO = road("Escalinata de El Calvario");
const UNIVERSIDAD = road("Av. Universidad");
const LINCOLN = road("Av. Abraham Lincoln");

export const COUNTS = { roads: 6, stops: 4 };

export const TERRITORIES: TerritoryOption[] = [
  { state: "Distrito Capital", municipalities: ["Libertador"] },
  { state: "Miranda", municipalities: ["Baruta", "Chacao", "El Hatillo", "Sucre"] },
];

export const ROADS: RoadRow[] = [
  { key: URDANETA, type: "avenida", modes: ["a pie", "transporte público", "vehículo adaptado"], terrain: "Asfalto, pendiente leve", status: "habilitada", segments: 4, stops: 2 },
  { key: BARALT, type: "avenida", modes: ["a pie", "transporte público"], terrain: "Asfalto", status: "cierre total por mantenimiento", segments: 5, stops: 1 },
  { key: SABANA_GRANDE, type: "bulevar", modes: ["a pie", "bicicleta"], terrain: "Adoquín, plano", status: "habilitada", segments: 3, stops: 0 },
  { key: CALVARIO, type: "caminería", modes: ["a pie"], terrain: "Escalones de concreto", status: "habilitada", segments: 2, stops: 0 },
  { key: UNIVERSIDAD, type: "avenida", modes: ["a pie", "transporte público"], terrain: "Asfalto", status: "habilitada", segments: 3, stops: 1 },
  { key: LINCOLN, type: "avenida", modes: ["a pie", "transporte público", "bicicleta"], terrain: "Asfalto", status: "habilitada", segments: 2, stops: 1 },
];

export const ROAD_LIST: ListConfig = { sortable: ["nombre", "tipo", "estado", "tramos", "paradas"], defaultSort: "nombre", pageSize: 5 };

export function roadDraft(row: RoadRow): RoadDraft {
  return { key: row.key, type: row.type, modes: row.modes, terrain: row.terrain, status: row.status };
}

function segmentOption(key: RoadKey, number: number): PickerOption {
  const segment = { road: key, number: number };
  return { value: encodeSegmentKey(segment), label: segmentLabel(segment), detail: key.municipality };
}

export const SEGMENT_OPTIONS: PickerOption[] = [
  segmentOption(URDANETA, 1),
  segmentOption(URDANETA, 2),
  segmentOption(URDANETA, 3),
  segmentOption(URDANETA, 4),
  segmentOption(BARALT, 2),
  segmentOption(BARALT, 3),
  segmentOption(UNIVERSIDAD, 2),
];

export const URDANETA_SEGMENTS: SegmentData[] = [
  { number: 1, hasSlope: false, hasStairs: false, connections: [SEGMENT_OPTIONS[1], SEGMENT_OPTIONS[4]], blockedReason: null },
  { number: 2, hasSlope: true, hasStairs: false, connections: [SEGMENT_OPTIONS[0], SEGMENT_OPTIONS[2]], blockedReason: null },
  { number: 3, hasSlope: false, hasStairs: false, connections: [SEGMENT_OPTIONS[1], SEGMENT_OPTIONS[3]], blockedReason: "Tiene una parada y una incidencia." },
  { number: 4, hasSlope: false, hasStairs: false, connections: [SEGMENT_OPTIONS[2]], blockedReason: null },
];

export const STOPS: StopRow[] = [
  { code: "MC-L1-08", name: "Estación Capitolio", modality: "metro", road: "Av. Universidad", segment: 2, status: "activa", fare: 5, frequency: 4, capacity: 1200 },
  { code: "MB-URD-03", name: "Parada Av. Urdaneta", modality: "autobús", road: "Av. Urdaneta", segment: 3, status: "activa", fare: 3.5, frequency: 12, capacity: 60 },
  { code: "MB-BAR-02", name: "Parada Av. Baralt", modality: "autobús", road: "Av. Baralt", segment: 3, status: "en mantenimiento", fare: 3.5, frequency: 15, capacity: 45 },
  { code: "MB-SBG-01", name: "Parada Plaza Venezuela", modality: "autobús", road: "Av. Abraham Lincoln", segment: 1, status: "fuera de servicio", fare: 3.5, frequency: 10, capacity: 80 },
];

export const STOP_LIST: ListConfig = { sortable: ["codigo", "nombre", "via", "estado", "tarifa", "frecuencia", "aforo"], defaultSort: "codigo", pageSize: 10 };

export const ROAD_SEGMENTS: RoadSegments[] = [
  { road: URDANETA, segments: [1, 2, 3, 4] },
  { road: BARALT, segments: [1, 2, 3, 4, 5] },
  { road: UNIVERSIDAD, segments: [1, 2, 3] },
  { road: LINCOLN, segments: [1, 2] },
];

// nivel_adecuacion aún no tiene CHECK: los valores los acuerda el equipo.
export const ADEQUACY_LEVELS = ["baja", "media", "alta"];

function landmarkOption(parish: string, name: string): PickerOption {
  return {
    value: encodeLandmarkKey({ state: "Distrito Capital", municipality: "Libertador", parish: parish, name: name }),
    label: name,
    detail: parish + " · Libertador",
  };
}

export const LANDMARK_OPTIONS: PickerOption[] = [
  landmarkOption("Catedral", "Casa Natal del Libertador"),
  landmarkOption("Catedral", "Plaza Bolívar"),
  landmarkOption("Altagracia", "Panteón Nacional"),
];

export const URDANETA_STOP: StopDraft = {
  code: "MB-URD-03",
  name: "Parada Av. Urdaneta",
  modality: "autobús",
  status: "activa",
  fare: "3,50",
  frequency: "12",
  capacity: "60",
  adequacy: "alta",
  schedule: [
    { days: ["lunes", "martes", "miércoles", "jueves", "viernes"], opens: "05:30", closes: "21:00" },
    { days: ["sábado", "domingo"], opens: "07:00", closes: "19:00" },
  ],
  equipment: ["techo o marquesina", "iluminación nocturna", "vigilancia"],
  road: URDANETA,
  segment: 3,
  latitude: "10.506120",
  longitude: "-66.909870",
  elevation: "905,40",
  nearby: [LANDMARK_OPTIONS[0]],
};

// Búsqueda, orden y página en memoria, como lo haría la rutina con WHERE, ORDER BY,
// LIMIT y OFFSET.
export function samplePage<Row>(
  rows: Row[],
  params: ListParams,
  text: (row: Row) => string,
  sortValue: (row: Row, column: string) => string | number,
): { rows: Row[]; total: number } {
  const needle = params.query.toLowerCase();
  function matches(row: Row): boolean {
    return text(row).toLowerCase().includes(needle);
  }
  function compare(left: Row, right: Row): number {
    const first = sortValue(left, params.sort);
    const second = sortValue(right, params.sort);
    if (typeof first === "number" && typeof second === "number") {
      return first - second;
    }
    return String(first).localeCompare(String(second), "es");
  }
  const filtered = rows.filter(matches).sort(compare);
  if (params.direction === "desc") {
    filtered.reverse();
  }
  return { rows: filtered.slice(params.offset, params.offset + params.limit), total: filtered.length };
}
