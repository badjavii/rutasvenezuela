// Desvío por incidencia (VA-2, criterio 2): un tramo conectado sirve de desvío si no
// tiene incidencias activas y su vía permite el modo de quien recorre. Además se
// descarta la vía con cierre total (decisión de implementación de la spec).
import { describe, expect, it } from "vitest";
import { asSentence, detourVerdict } from "./detour";

const CLEAR = { activeIncident: null, allowsMode: true, roadClosed: false };

function clearSegmentIsUsable(): void {
  expect(detourVerdict(CLEAR, "a pie")).toEqual({ usable: true, reason: "Sin incidencias activas · permite ir a pie" });
  expect(detourVerdict(CLEAR, "bicicleta")).toEqual({ usable: true, reason: "Sin incidencias activas · permite ir en bicicleta" });
}

function closedRoadIsDiscardedFirst(): void {
  const closed = { activeIncident: { number: 377, narrative: "Alumbrado caído." }, allowsMode: false, roadClosed: true };
  expect(detourVerdict(closed, "a pie")).toEqual({ usable: false, reason: "Descartado: la vía tiene cierre total por mantenimiento" });
}

function activeIncidentDiscards(): void {
  const blocked = { activeIncident: { number: 377, narrative: "Alumbrado caído." }, allowsMode: true, roadClosed: false };
  expect(detourVerdict(blocked, "a pie")).toEqual({ usable: false, reason: "Descartado: incidencia activa n.º 377 (Alumbrado caído.)" });
}

function modeNotAllowedDiscards(): void {
  const noMode = { activeIncident: null, allowsMode: false, roadClosed: false };
  expect(detourVerdict(noMode, "a pie")).toEqual({ usable: false, reason: "Descartado: no permite ir a pie" });
  expect(detourVerdict(noMode, "transporte público")).toEqual({ usable: false, reason: "Descartado: no permite ir en transporte público" });
  expect(detourVerdict(noMode, "vehículo adaptado")).toEqual({ usable: false, reason: "Descartado: no permite ir en vehículo adaptado" });
}

function describeDetourVerdict(): void {
  it("propone un tramo libre que permite el modo", clearSegmentIsUsable);
  it("descarta primero la vía con cierre total", closedRoadIsDiscardedFirst);
  it("descarta el tramo con una incidencia activa y dice cuál", activeIncidentDiscards);
  it("descarta la vía que no permite el modo de transporte", modeNotAllowedDiscards);
}

describe("detourVerdict", describeDetourVerdict);

// La narrativa la escribe quien reporta; el aviso la cierra con punto si no lo trae.
function closesNarrative(): void {
  expect(asSentence("Paso cerrado")).toBe("Paso cerrado.");
  expect(asSentence("  Alumbrado caído.  ")).toBe("Alumbrado caído.");
  expect(asSentence("¿Vía cerrada?")).toBe("¿Vía cerrada?");
  expect(asSentence("¡Cuidado!")).toBe("¡Cuidado!");
}
it("cierra la narrativa con punto si no lo trae", closesNarrative);
