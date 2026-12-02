import { decodeKeyParts, encodeKeyParts } from "./key-parts";

// Clave de un guía (pk_guia): rtn y codigo_licencia, ambos VARCHAR(30) NOT NULL.

export interface GuideKey {
  rtn: string;
  license: string;
}

const MAX_LENGTHS = [30, 30];

export function encodeGuideKey(key: GuideKey): string {
  return encodeKeyParts([key.rtn, key.license]);
}

export function decodeGuideKey(value: string): GuideKey | null {
  const parts = decodeKeyParts(value, MAX_LENGTHS);
  if (parts === null) {
    return null;
  }
  return { rtn: parts[0], license: parts[1] };
}
