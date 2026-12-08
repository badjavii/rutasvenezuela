// Clave de un tramo (pk_tramo): la vía (estado, municipio, nombre) y su número. Las
// conexiones entre tramos (HU-35.1) envían una por tramo conectado.
import { describe, expect, it } from "vitest";
import { decodeSegmentKey, encodeSegmentKey, segmentLabel } from "./segment-key";
import type { SegmentKey } from "./segment-key";

const tramo: SegmentKey = { road: { state: "Distrito Capital", municipality: "Libertador", name: "Av. Urdaneta" }, number: 3 };

function roundTrip(): void {
  expect(decodeSegmentKey(encodeSegmentKey(tramo))).toEqual(tramo);
}

function rejectsBadNumbers(): void {
  expect(decodeSegmentKey('["Distrito Capital","Libertador","Av. Urdaneta","0"]')).toBeNull();
  expect(decodeSegmentKey('["Distrito Capital","Libertador","Av. Urdaneta","2.5"]')).toBeNull();
  expect(decodeSegmentKey('["Distrito Capital","Libertador","Av. Urdaneta","tres"]')).toBeNull();
  expect(decodeSegmentKey('["Distrito Capital","Libertador","Av. Urdaneta","99999999999"]')).toBeNull();
  expect(decodeSegmentKey('["Distrito Capital","Libertador","3"]')).toBeNull();
}

function labelsTheSegment(): void {
  expect(segmentLabel(tramo)).toBe("Av. Urdaneta · tramo 3");
}

function describeSegmentKey(): void {
  it("ida y vuelta de la clave de un tramo", roundTrip);
  it("rechaza números de tramo que no son enteros positivos", rejectsBadNumbers);
  it("nombra el tramo con su vía", labelsTheSegment);
}

describe("clave de tramo", describeSegmentKey);
