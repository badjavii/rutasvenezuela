import { decodeKeyParts, encodeKeyParts } from "./key-parts";

// Clave de un hito en el modelo (pk_hito): estado, municipio, parroquia y nombre, los
// cuatro VARCHAR(100) NOT NULL.

export interface LandmarkKey {
  state: string;
  municipality: string;
  parish: string;
  name: string;
}

const MAX_LENGTHS = [100, 100, 100, 100];

export function landmarkKeyParts(key: LandmarkKey): string[] {
  return [key.state, key.municipality, key.parish, key.name];
}

export function encodeLandmarkKey(key: LandmarkKey): string {
  return encodeKeyParts(landmarkKeyParts(key));
}

export function landmarkKeyFromParts(parts: string[]): LandmarkKey {
  return { state: parts[0], municipality: parts[1], parish: parts[2], name: parts[3] };
}

/**
 * Enlace a la ficha del hito (V03), con cada parte de su clave codificada para la URL.
 */
export function landmarkHref(key: LandmarkKey): string {
  return "/hitos/" + landmarkKeyParts(key).map(encodeURIComponent).join("/");
}

export function decodeLandmarkKey(value: string): LandmarkKey | null {
  const parts = decodeKeyParts(value, MAX_LENGTHS);
  if (parts === null) {
    return null;
  }
  return landmarkKeyFromParts(parts);
}
