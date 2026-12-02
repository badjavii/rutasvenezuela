import "server-only";

import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import { parseDateRange } from "@/server/routes/date-range";
import type { TerritoryOption } from "@/lib/territory";

// Filtros del reporte RP-3 (V21). Fechas de inicio del recorrido (criterio 3): sin
// fechas, los últimos 90 días, como dice la definición de V21. Estado y municipio
// (criterio 5): solo los de competencia de la institución; otro valor no filtra. El
// gestor vuelve a limitar las rutas a la competencia, así que esto es solo de la vista.

export interface RouteFlowFilters {
  from: string;
  to: string;
  error: string;
  state: string;
  municipality: string;
}

const DEFAULT_DAYS = 90;

const caracasFormat = new Intl.DateTimeFormat("en-CA", { timeZone: "America/Caracas", year: "numeric", month: "2-digit", day: "2-digit" });

// Fecha de hoy en Venezuela (AAAA-MM-DD), para el rango por defecto.
export function caracasDate(now: Date): string {
  return caracasFormat.format(now);
}

function daysBefore(isoDate: string, days: number): string {
  const date = new Date(isoDate + "T00:00:00Z");
  date.setUTCDate(date.getUTCDate() - days);
  return date.toISOString().slice(0, 10);
}

export function parseRouteFlowFilters(raw: RawSearchParams, competence: TerritoryOption[], today: string): RouteFlowFilters {
  const range = parseDateRange(raw);
  let from = range.from;
  let to = range.to;
  if (from === "" && to === "") {
    from = daysBefore(today, DEFAULT_DAYS);
    to = today;
  }
  let state = "";
  let municipality = "";
  const chosenState = firstValue(raw.estado);
  const chosenMunicipality = firstValue(raw.municipio);
  for (const territory of competence) {
    if (territory.state === chosenState) {
      state = territory.state;
      if (territory.municipalities.includes(chosenMunicipality)) {
        municipality = chosenMunicipality;
      }
    }
  }
  return { from: from, to: to, error: range.error, state: state, municipality: municipality };
}
