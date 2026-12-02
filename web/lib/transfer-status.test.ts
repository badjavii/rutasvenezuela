// Paradas de transbordo (HU-05): resume el estado de una parada de la secuencia para
// el visitante. Los datos (estado, cierre de la vía, incidencias del tramo y de los
// conectados) los devuelve el gestor; esto solo elige el texto y el tono.
import { describe, expect, it } from "vitest";
import { transferStatus } from "./transfer-status";

function closedRoadIsNotOffered(): void {
  expect(transferStatus({ stopStatus: "en mantenimiento", roadClosed: true, incidentStatuses: ["activa"] })).toEqual({
    tone: "neutral",
    label: "No se ofrece para transbordo",
    dimmed: true,
  });
}

function stopThatIsNotActive(): void {
  expect(transferStatus({ stopStatus: "fuera de servicio", roadClosed: false, incidentStatuses: [] })).toEqual({
    tone: "neutral",
    label: "Parada fuera de servicio",
    dimmed: false,
  });
  expect(transferStatus({ stopStatus: "en mantenimiento", roadClosed: false, incidentStatuses: ["preliminar"] })).toEqual({
    tone: "warn",
    label: "Parada en mantenimiento",
    dimmed: false,
  });
}

function activeIncidentWins(): void {
  expect(transferStatus({ stopStatus: "activa", roadClosed: false, incidentStatuses: ["preliminar", "activa"] })).toEqual({
    tone: "crit",
    label: "Con incidencia activa en su tramo o en uno conectado",
    dimmed: false,
  });
}

function preliminaryIsOnlyANotice(): void {
  expect(transferStatus({ stopStatus: "activa", roadClosed: false, incidentStatuses: ["preliminar"] })).toEqual({
    tone: "warn",
    label: "Disponible para transbordo, con aviso",
    dimmed: false,
  });
}

function operativeStop(): void {
  expect(transferStatus({ stopStatus: "activa", roadClosed: false, incidentStatuses: [] })).toEqual({
    tone: "ok",
    label: "Disponible para transbordo",
    dimmed: false,
  });
}

function describeTransferStatus(): void {
  it("no ofrece la parada si su vía tiene cierre total", closedRoadIsNotOffered);
  it("dice el estado de una parada que no está activa", stopThatIsNotActive);
  it("marca la incidencia activa antes que el aviso preliminar", activeIncidentWins);
  it("deja la incidencia preliminar como aviso", preliminaryIsOnlyANotice);
  it("ofrece la parada activa y sin incidencias", operativeStop);
}

describe("transferStatus", describeTransferStatus);
