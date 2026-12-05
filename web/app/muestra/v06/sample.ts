import type { DetourOption, TripDetour, TripIncident } from "@/components/views/my-trips/detour-card";
import type { ActiveTrip, TripHistoryRow } from "@/components/views/my-trips/my-trips-views";
import type { ListConfig } from "@/server/lists";

// Datos de ejemplo de V06, solo para /muestra. El gestor devuelve los recorridos del
// visitante de la sesión y, para el desvío, los tramos conectados con sus datos.

export const BASE_PATH = "/muestra/v06";

export type TripPreviewState = "desvio" | "preliminar" | "sindesvio" | "ninguno";

const FUNDACIONAL = { state: "Distrito Capital", municipality: "Libertador", name: "Ruta Fundacional de Caracas" };

function landmark(parish: string, name: string, order: number, passedAt: string | null) {
  return { key: { state: "Distrito Capital", municipality: "Libertador", parish: parish, name: name }, order: order, name: name, passedAt: passedAt };
}

const INCIDENT: TripIncident = {
  number: 398,
  severity: "crítico",
  status: "activa",
  narrative: "Hundimiento de calzada frente a la esquina de Pelota.",
  road: "Av. Urdaneta",
  segment: 3,
};

const PRELIMINARY: TripIncident = {
  number: 415,
  severity: "bajo",
  status: "preliminar",
  narrative: "Semáforo dañado.",
  road: "Av. Universidad",
  segment: 4,
};

// Modos que permite cada vía de los tramos conectados (via_modo).
const ROAD_MODES: Record<string, string[]> = {
  "Av. Urdaneta": ["a pie", "transporte público", "vehículo adaptado"],
  "Esquina Pelota a Punceres": ["a pie"],
  "Av. Sur 4": ["a pie", "bicicleta", "transporte público"],
  "Viaducto Nueva República": ["transporte público", "vehículo adaptado"],
};

function option(road: string, segment: number, mode: string, incident: { number: number; narrative: string } | null): DetourOption {
  return { road: road, segment: segment, activeIncident: incident, allowsMode: ROAD_MODES[road].includes(mode), roadClosed: false };
}

function sampleDetour(state: TripPreviewState, mode: string): TripDetour | null {
  if (state === "preliminar") {
    return { incident: PRELIMINARY, mode: mode, modeFromRoute: false, options: [] };
  }
  if (state === "desvio") {
    return {
      incident: INCIDENT,
      mode: mode,
      modeFromRoute: false,
      options: [
        option("Av. Urdaneta", 2, mode, null),
        option("Esquina Pelota a Punceres", 1, mode, null),
        option("Av. Sur 4", 2, mode, { number: 377, narrative: "Alumbrado caído." }),
        option("Viaducto Nueva República", 1, mode, null),
      ],
    };
  }
  if (state === "sindesvio") {
    return {
      incident: INCIDENT,
      mode: mode,
      modeFromRoute: false,
      options: [
        option("Av. Urdaneta", 2, mode, { number: 421, narrative: "Protesta en la vía." }),
        option("Esquina Pelota a Punceres", 1, mode, { number: 423, narrative: "Colapso de cloaca." }),
        option("Av. Sur 4", 2, mode, { number: 377, narrative: "Alumbrado caído." }),
        option("Viaducto Nueva República", 1, mode, null),
      ],
    };
  }
  return null;
}

function sampleDetours(state: TripPreviewState, mode: string): TripDetour[] {
  const detour = sampleDetour(state, mode);
  if (detour === null) {
    return [];
  }
  return [detour];
}

export function sampleActiveTrips(state: TripPreviewState, mode: string): ActiveTrip[] {
  if (state === "ninguno") {
    return [];
  }
  return [
    {
      id: 118734,
      route: FUNDACIONAL,
      routeKind: "fija",
      visitor: "Visitante de muestra",
      startedAt: "2026-12-01 08:12:00",
      elapsedSeconds: 3984,
      landmarks: [
        landmark("Catedral", "Plaza Bolívar", 1, "2026-12-01 08:14:00"),
        landmark("Catedral", "Catedral de Caracas", 3, "2026-12-01 08:41:00"),
        landmark("Catedral", "Casa Natal del Libertador", 4, "2026-12-01 09:05:00"),
        landmark("Altagracia", "Panteón Nacional", 8, null),
      ],
      previousTripDate: "2026-10-18",
      detours: sampleDetours(state, mode),
    },
  ];
}

export const HISTORY: TripHistoryRow[] = [
  { id: 118734, route: FUNDACIONAL, startedAt: "2026-12-01 08:12:00", finishedAt: null, status: null, passed: 3, total: 4 },
  {
    id: 109215,
    route: { state: "Distrito Capital", municipality: "Libertador", name: "Paseo Los Próceres" },
    startedAt: "2026-10-25 09:02:00",
    finishedAt: "2026-10-25 11:10:00",
    status: "completado",
    passed: 6,
    total: 6,
  },
  { id: 101877, route: FUNDACIONAL, startedAt: "2026-10-18 08:30:00", finishedAt: "2026-10-18 11:58:00", status: "completado", passed: 4, total: 4 },
  {
    id: 98340,
    route: { state: "Miranda", municipality: "Sucre", name: "Petare colonial" },
    startedAt: "2026-10-12 14:20:00",
    finishedAt: "2026-10-12 15:47:00",
    status: "abandonado",
    passed: 2,
    total: 5,
  },
  {
    id: 95002,
    route: { state: "Distrito Capital", municipality: "Libertador", name: "Caracas de los techos rojos" },
    startedAt: "2026-10-02 16:05:00",
    finishedAt: "2026-10-02 18:40:00",
    status: "completado",
    passed: 6,
    total: 6,
  },
];

export const HISTORY_LIST: ListConfig = { sortable: ["id", "ruta", "inicio", "estado"], defaultSort: "inicio", pageSize: 10 };

export function sampleRouteLink(): string {
  return "/muestra/v04";
}
