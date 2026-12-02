import { decodeKeyParts, encodeKeyParts } from "./key-parts";

// Clave de un tramo (pk_tramo): la vía (estado, municipio y nombre, VARCHAR(100)) y su
// numero_tramo (INTEGER).

export interface RoadKey {
  state: string;
  municipality: string;
  name: string;
}

export interface SegmentKey {
  road: RoadKey;
  number: number;
}

const MAX_LENGTHS = [100, 100, 100, 10];
const MAX_INTEGER = 2147483647;

export function encodeRoadKey(road: RoadKey): string {
  return encodeKeyParts([road.state, road.municipality, road.name]);
}

export function decodeRoadKey(value: string): RoadKey | null {
  const parts = decodeKeyParts(value, [100, 100, 100]);
  if (parts === null) {
    return null;
  }
  return { state: parts[0], municipality: parts[1], name: parts[2] };
}

export function encodeSegmentKey(key: SegmentKey): string {
  return encodeKeyParts([key.road.state, key.road.municipality, key.road.name, String(key.number)]);
}

export function decodeSegmentKey(value: string): SegmentKey | null {
  const parts = decodeKeyParts(value, MAX_LENGTHS);
  if (parts === null || !/^[1-9][0-9]*$/.test(parts[3])) {
    return null;
  }
  const number = Number(parts[3]);
  if (number > MAX_INTEGER) {
    return null;
  }
  return { road: { state: parts[0], municipality: parts[1], name: parts[2] }, number: number };
}

export function segmentLabel(key: SegmentKey): string {
  return key.road.name + " · tramo " + key.number;
}
