import { decodeKeyParts, encodeKeyParts } from "./key-parts";
import { landmarkKeyFromParts, landmarkKeyParts } from "./landmark-key";
import type { LandmarkKey } from "./landmark-key";

// Elemento de la secuencia de una ruta fija: un hito (conforma) o una parada (usa,
// por codigo_terminal VARCHAR(30)). Viaja con su tipo delante de la clave.

export type RouteElement = { kind: "hito"; landmark: LandmarkKey } | { kind: "parada"; terminalCode: string };

const KIND_LENGTH = 6;

export function encodeRouteElement(element: RouteElement): string {
  if (element.kind === "parada") {
    return encodeKeyParts(["parada", element.terminalCode]);
  }
  return encodeKeyParts(["hito", ...landmarkKeyParts(element.landmark)]);
}

export function decodeRouteElement(value: string): RouteElement | null {
  const stop = decodeKeyParts(value, [KIND_LENGTH, 30]);
  if (stop !== null && stop[0] === "parada") {
    return { kind: "parada", terminalCode: stop[1] };
  }
  const landmark = decodeKeyParts(value, [KIND_LENGTH, 100, 100, 100, 100]);
  if (landmark !== null && landmark[0] === "hito") {
    return { kind: "hito", landmark: landmarkKeyFromParts(landmark.slice(1)) };
  }
  return null;
}
