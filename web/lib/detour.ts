// Desvío por incidencia (VA-2). El gestor devuelve los tramos conectados al tramo
// afectado con lo que hace falta para decidir; esto dice si el tramo sirve de desvío y
// por qué. El orden de los motivos solo elige qué se explica primero.

export interface DetourCandidate {
  activeIncident: { number: number; narrative: string } | null;
  allowsMode: boolean;
  roadClosed: boolean;
}

export interface DetourVerdict {
  usable: boolean;
  reason: string;
}

// «ir a pie», «ir en bicicleta», «ir en transporte público».
function goingBy(mode: string): string {
  if (mode === "a pie") {
    return "ir a pie";
  }
  return "ir en " + mode;
}

// La narrativa la escribe quien reporta la incidencia; dentro del aviso va como una
// oración, así que se cierra con punto si no trae uno.
export function asSentence(narrative: string): string {
  const trimmed = narrative.trim();
  if (/[.!?]$/.test(trimmed)) {
    return trimmed;
  }
  return trimmed + ".";
}

export function detourVerdict(candidate: DetourCandidate, mode: string): DetourVerdict {
  if (candidate.roadClosed) {
    return { usable: false, reason: "Descartado: la vía tiene cierre total por mantenimiento" };
  }
  if (candidate.activeIncident !== null) {
    return {
      usable: false,
      reason: "Descartado: incidencia activa n.º " + candidate.activeIncident.number + " (" + candidate.activeIncident.narrative + ")",
    };
  }
  if (!candidate.allowsMode) {
    return { usable: false, reason: "Descartado: no permite " + goingBy(mode) };
  }
  return { usable: true, reason: "Sin incidencias activas · permite " + goingBy(mode) };
}
