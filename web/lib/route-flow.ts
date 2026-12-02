// Cálculos de presentación del reporte RP-3 (V21): el gestor entrega por ruta los
// recorridos iniciados, completados y abandonados, y el promedio y la cantidad de sus
// evaluaciones; aquí se arma la fila de totales y la escala del gráfico.

export interface RouteFlowCounts {
  started: number;
  completed: number;
  abandoned: number;
  rating: number | null;
  safety: number | null;
  evaluations: number;
}

export interface RouteFlowTotals {
  routes: number;
  started: number;
  completed: number;
  abandoned: number;
  ongoing: number;
  evaluations: number;
  rating: number | null;
  safety: number | null;
}

// Completados entre iniciados (decisión de implementación de RP-3); null sin iniciados.
export function completionRatio(completed: number, started: number): number | null {
  if (started === 0) {
    return null;
  }
  return completed / started;
}

// Los promedios del total pesan cada ruta por sus evaluaciones: es el promedio de todas
// las evaluaciones (criterio 2), no el promedio de los promedios.
export function routeFlowTotals(rows: RouteFlowCounts[]): RouteFlowTotals {
  let started = 0;
  let completed = 0;
  let abandoned = 0;
  let evaluations = 0;
  let ratingSum = 0;
  let safetySum = 0;
  for (const row of rows) {
    started += row.started;
    completed += row.completed;
    abandoned += row.abandoned;
    if (row.rating !== null && row.safety !== null && row.evaluations > 0) {
      evaluations += row.evaluations;
      ratingSum += row.rating * row.evaluations;
      safetySum += row.safety * row.evaluations;
    }
  }
  let rating: number | null = null;
  let safety: number | null = null;
  if (evaluations > 0) {
    rating = ratingSum / evaluations;
    safety = safetySum / evaluations;
  }
  return { routes: rows.length, started, completed, abandoned, ongoing: started - completed - abandoned, evaluations, rating, safety };
}

const NICE_FACTORS = [1, 2, 2.5, 5];
const MAX_STEPS = 5;

// Marcas del eje: el paso redondo (1, 2, 2,5 o 5 por una potencia de 10) más pequeño
// que cubre el máximo en a lo sumo cinco pasos.
export function axisTicks(max: number): number[] {
  if (max <= 0) {
    return [0, 1];
  }
  let step = 0;
  let power = 1;
  while (step === 0) {
    for (const factor of NICE_FACTORS) {
      if (step === 0 && Math.ceil(max / (factor * power)) <= MAX_STEPS) {
        step = factor * power;
      }
    }
    power *= 10;
  }
  const ticks: number[] = [];
  const count = Math.ceil(max / step);
  for (let index = 0; index <= count; index++) {
    ticks.push(index * step);
  }
  return ticks;
}
