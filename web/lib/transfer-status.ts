// Paradas de transbordo (HU-05). El gestor devuelve el estado de la parada, si su vía
// tiene cierre total y el estado de las incidencias de su tramo y de los conectados;
// esto elige el resumen que ve el visitante. Una parada en una vía con cierre total no
// se ofrece para transbordo (criterio 3) y una incidencia preliminar es solo un aviso
// (criterio 2).

export type TransferTone = "ok" | "warn" | "crit" | "neutral";

export interface TransferInput {
  stopStatus: string;
  roadClosed: boolean;
  incidentStatuses: string[];
}

export interface TransferStatus {
  tone: TransferTone;
  label: string;
  dimmed: boolean;
}

export function transferStatus(input: TransferInput): TransferStatus {
  if (input.roadClosed) {
    return { tone: "neutral", label: "No se ofrece para transbordo", dimmed: true };
  }
  if (input.stopStatus === "fuera de servicio") {
    return { tone: "neutral", label: "Parada fuera de servicio", dimmed: false };
  }
  if (input.stopStatus === "en mantenimiento") {
    return { tone: "warn", label: "Parada en mantenimiento", dimmed: false };
  }
  if (input.incidentStatuses.includes("activa")) {
    return { tone: "crit", label: "Con incidencia activa en su tramo o en uno conectado", dimmed: false };
  }
  if (input.incidentStatuses.includes("preliminar")) {
    return { tone: "warn", label: "Disponible para transbordo, con aviso", dimmed: false };
  }
  return { tone: "ok", label: "Disponible para transbordo", dimmed: false };
}
