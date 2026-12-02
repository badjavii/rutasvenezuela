import "server-only";

import { MODE_SPEEDS, SERVICE_TYPOLOGIES } from "@/lib/catalog-values";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";

// Filtros de la pestaña Servicios de V04 (HU-04): tipología (criterio 1), punto de
// partida (criterio 3) y modo de transporte (criterio 5). La posición actual llega
// como latitud y longitud desde el navegador del visitante.

export type ServiceOrigin = "inicio" | "posicion";

export interface Position {
  latitude: number;
  longitude: number;
}

export interface ServiceFilters {
  typology: string;
  origin: ServiceOrigin;
  mode: string;
  position: Position | null;
  needsPosition: boolean;
}

const COORDINATE = /^-?[0-9]{1,3}(\.[0-9]{1,8})?$/;

function parseCoordinate(value: string, limit: number): number | null {
  if (!COORDINATE.test(value)) {
    return null;
  }
  const number = Number(value);
  if (Math.abs(number) > limit) {
    return null;
  }
  return number;
}

function parsePosition(raw: RawSearchParams): Position | null {
  const latitude = parseCoordinate(firstValue(raw.lat), 90);
  const longitude = parseCoordinate(firstValue(raw.lon), 180);
  if (latitude === null || longitude === null) {
    return null;
  }
  return { latitude: latitude, longitude: longitude };
}

export function parseServiceFilters(raw: RawSearchParams): ServiceFilters {
  let typology = firstValue(raw.tipologia);
  if (!SERVICE_TYPOLOGIES.includes(typology)) {
    typology = SERVICE_TYPOLOGIES[0];
  }
  let mode = firstValue(raw.modo);
  if (!(mode in MODE_SPEEDS)) {
    mode = "a pie";
  }
  if (firstValue(raw.desde) !== "posicion") {
    return { typology: typology, origin: "inicio", mode: mode, position: null, needsPosition: false };
  }
  const position = parsePosition(raw);
  return { typology: typology, origin: "posicion", mode: mode, position: position, needsPosition: position === null };
}
