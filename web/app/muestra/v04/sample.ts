import type { AssignedGuide } from "@/components/views/route-detail/guides-panel";
import type { RouteOverview, RouteStep } from "@/components/views/route-detail/route-detail";
import type { ServiceResult } from "@/components/views/route-detail/services-panel";
import type { RouteStop } from "@/components/views/route-detail/stops-panel";
import type { TimingLandmark, TimingSummary } from "@/components/views/route-detail/timing-panel";
import { MODE_SPEEDS } from "@/lib/catalog-values";
import type { RouteReview } from "@/lib/route-reviews";
import type { ServiceFilters } from "@/server/routes/service-filters";

// Datos de ejemplo de V04, solo para /muestra. Las vistas reales los piden al gestor.
// Con ?vacio=1 cada pestaña muestra su estado vacío.

export const BASE_PATH = "/muestra/v04";

export const REVIEWS: RouteReview[] = [
  { codigo_resena: "M-01", autor: "Ana Rojas", calificacion: 4, indice_seguridad: 4,
    fecha_emision: "2026-11-15", opinion_textual: "Me gustó caminar desde la plaza hasta el Panteón.", recorrido_verificado: true },
  { codigo_resena: "M-02", autor: "Ana Rojas", calificacion: 5, indice_seguridad: 5,
    fecha_emision: "2026-11-20", opinion_textual: "Volví temprano y pude entrar a la Catedral.", recorrido_verificado: true },
];

export const OVERVIEW: RouteOverview = {
  key: { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional de Caracas" },
  kind: "fija",
  categories: ["Histórico", "Religioso", "Museo"],
  durationMinutes: 200,
  bestStart: "08:00",
  difficulty: "baja",
  rating: 4.5,
  ratingCount: REVIEWS.length,
  guides: ["RTN 0187-2214", "RTN 0233-9051"],
};

export const STEPS: RouteStep[] = [
  { order: 1, kind: "hito", name: "Plaza Bolívar", detail: "Hito", distanceFromPrevious: null, position: { latitude: 10.50612, longitude: -66.91464 }, unavailable: false, landmark: null },
  { order: 2, kind: "parada", name: "Estación Capitolio", detail: "Parada · Metro", distanceFromPrevious: 350, position: { latitude: 10.5052, longitude: -66.9172 }, unavailable: false, landmark: null },
  { order: 3, kind: "hito", name: "Catedral de Caracas", detail: "Hito", distanceFromPrevious: 260, position: { latitude: 10.5069, longitude: -66.9137 }, unavailable: false, landmark: null },
  { order: 4, kind: "hito", name: "Casa Natal del Libertador", detail: "Hito", distanceFromPrevious: 300, position: { latitude: 10.5049, longitude: -66.9122 }, unavailable: false, landmark: null },
  { order: 5, kind: "parada", name: "Estación La Hoyada", detail: "Parada · Metro", distanceFromPrevious: 540, position: { latitude: 10.5025, longitude: -66.9101 }, unavailable: false, landmark: null },
  { order: 6, kind: "parada", name: "Parada Av. Baralt", detail: "Parada · Autobús", distanceFromPrevious: 610, position: { latitude: 10.5094, longitude: -66.9171 }, unavailable: true, landmark: null },
  { order: 7, kind: "parada", name: "Parada Av. Urdaneta", detail: "Parada · Autobús", distanceFromPrevious: 480, position: { latitude: 10.5101, longitude: -66.9131 }, unavailable: false, landmark: null },
  { order: 8, kind: "hito", name: "Panteón Nacional", detail: "Hito", distanceFromPrevious: 560, position: { latitude: 10.5131, longitude: -66.9118 }, unavailable: false, landmark: null },
];

// Ruta dinámica privada de otro visitante: la muestra no la deja iniciar.
export const PRIVATE_OVERVIEW: RouteOverview = {
  key: { state: "Distrito Capital", municipality: "Libertador", name: "Mi Pastora" },
  kind: "dinámica",
  categories: ["Histórico"],
  durationMinutes: null,
  bestStart: null,
  difficulty: null,
  rating: null,
  ratingCount: 0,
  guides: [],
};

export const PRIVATE_STEPS: RouteStep[] = [
  { order: 1, kind: "hito", name: "Iglesia de La Pastora", detail: "Hito", distanceFromPrevious: null, position: null, unavailable: false, landmark: null },
  { order: 2, kind: "hito", name: "Plaza La Pastora", detail: "Hito", distanceFromPrevious: 240, position: null, unavailable: false, landmark: null },
  { order: 3, kind: "hito", name: "Panteón Nacional", detail: "Hito", distanceFromPrevious: 900, position: null, unavailable: false, landmark: null },
];

export const COUNTS = { paradas: 4, valoraciones: REVIEWS.length, promociones: 2, guias: 2 };

const WEEKDAYS: ("lunes" | "martes" | "miércoles" | "jueves" | "viernes")[] = ["lunes", "martes", "miércoles", "jueves", "viernes"];

interface SampleService {
  typology: string;
  result: Omit<ServiceResult, "minutes">;
}

const SERVICES: SampleService[] = [
  {
    typology: "gastronómico",
    result: {
      rif: "J-40123456-7",
      name: "Arepera Doña Petra",
      near: "Casa Natal del Libertador",
      nearKind: "hito",
      schedule: [
        { days: [...WEEKDAYS, "sábado"], opens: "07:00", closes: "15:00" },
        { days: ["domingo"], opens: "08:00", closes: "13:00" },
      ],
      distance: 1040,
    },
  },
  {
    typology: "gastronómico",
    result: {
      rif: "J-30987654-1",
      name: "Café San Jacinto",
      near: "Estación Capitolio",
      nearKind: "parada",
      schedule: [{ days: WEEKDAYS, opens: "06:30", closes: "18:00" }],
      distance: 520,
    },
  },
  {
    typology: "gastronómico",
    result: {
      rif: "J-41234098-2",
      name: "Panadería La Catedral",
      near: "Catedral de Caracas",
      nearKind: "hito",
      schedule: [{ days: ["lunes", "martes", "miércoles", "jueves", "viernes", "sábado", "domingo"], opens: "06:00", closes: "20:00" }],
      distance: 690,
    },
  },
  {
    typology: "gastronómico",
    result: {
      rif: "J-29876123-0",
      name: "Fonda El Panteón",
      near: "Panteón Nacional",
      nearKind: "hito",
      schedule: [{ days: ["sábado", "domingo"], opens: "11:00", closes: "17:00" }],
      distance: 3080,
    },
  },
  {
    typology: "sanitario",
    result: {
      rif: "J-40555123-4",
      name: "Farmacia Plaza Bolívar",
      near: "Plaza Bolívar",
      nearKind: "hito",
      schedule: [{ days: WEEKDAYS, opens: "08:00", closes: "19:00" }],
      distance: 120,
    },
  },
];

function byDistance(first: ServiceResult, second: ServiceResult): number {
  return first.distance - second.distance;
}

// El gestor calcula la distancia y el tiempo; la muestra imita el resultado. Desde la
// posición actual usa una distancia en línea recta inventada (la mitad).
export function sampleServices(filters: ServiceFilters, empty: boolean): ServiceResult[] {
  if (empty || filters.needsPosition) {
    return [];
  }
  const metersPerMinute = (MODE_SPEEDS[filters.mode] * 1000) / 60;
  const results: ServiceResult[] = [];
  for (const service of SERVICES) {
    if (service.typology !== filters.typology) {
      continue;
    }
    let distance = service.result.distance;
    if (filters.origin === "posicion") {
      distance = Math.round(distance / 2);
    }
    results.push({ ...service.result, distance: distance, minutes: distance / metersPerMinute });
  }
  return results.sort(byDistance);
}

export const STOPS: RouteStop[] = [
  { order: 2, code: "MC-L1-08", name: "Estación Capitolio", modality: "metro", road: "Av. Universidad", segment: 2, status: "activa", roadClosed: false, connectedSegments: 3, incidents: [] },
  {
    order: 5,
    code: "MC-L1-10",
    name: "Estación La Hoyada",
    modality: "metro",
    road: "Av. Universidad",
    segment: 4,
    status: "activa",
    roadClosed: false,
    connectedSegments: 2,
    incidents: [
      {
        number: 412,
        severity: "medio",
        status: "preliminar",
        narrative: "Fuga de aguas blancas en la acera.",
        estimatedResolution: "2026-11-20",
        road: "Calle Este 2",
        segment: 1,
        connected: true,
      },
    ],
  },
  { order: 6, code: "MB-BAR-02", name: "Parada Av. Baralt", modality: "autobús", road: "Av. Baralt", segment: 3, status: "en mantenimiento", roadClosed: true, connectedSegments: 2, incidents: [] },
  {
    order: 7,
    code: "MB-URD-03",
    name: "Parada Av. Urdaneta",
    modality: "autobús",
    road: "Av. Urdaneta",
    segment: 3,
    status: "activa",
    roadClosed: false,
    connectedSegments: 2,
    incidents: [
      {
        number: 398,
        severity: "crítico",
        status: "activa",
        narrative: "Hundimiento de calzada frente a la esquina de Pelota.",
        estimatedResolution: "2026-11-09",
        road: "Av. Urdaneta",
        segment: 3,
        connected: false,
      },
    ],
  },
];

export const TIMING_SUMMARY: TimingSummary = { started: 1284, completed: 1103, abandoned: 158 };
export const NO_TRIPS: TimingSummary = { started: 0, completed: 0, abandoned: 0 };

export const TIMING: TimingLandmark[] = [
  { order: 1, name: "Plaza Bolívar", passedRatio: 0.982, abandonedAfter: 32, minutesToNext: 22 },
  { order: 3, name: "Catedral de Caracas", passedRatio: 0.957, abandonedAfter: 49, minutesToNext: 26 },
  { order: 4, name: "Casa Natal del Libertador", passedRatio: 0.919, abandonedAfter: 77, minutesToNext: 78 },
  { order: 8, name: "Panteón Nacional", passedRatio: 0.859, abandonedAfter: 0, minutesToNext: null },
];

export const GUIDES: AssignedGuide[] = [
  {
    key: { rtn: "0187-2214", license: "LIC-DC-5530" },
    accreditation: "Guía turístico nacional",
    years: 12,
    languages: ["Español", "Inglés"],
    specialties: ["Historia colonial", "Independencia"],
    hourlyRate: 320,
  },
  {
    key: { rtn: "0233-9051", license: "LIC-DC-6102" },
    accreditation: "Guía turístico nacional",
    years: 8,
    languages: ["Español", "Italiano"],
    specialties: ["Arquitectura", "Arte sacro"],
    hourlyRate: 280,
  },
];
