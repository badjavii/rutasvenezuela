// Tiempos reales de una ruta (VA-1). El gestor cuenta los abandonos por hito; esto
// solo marca el hito con más abandonos para resaltarlo (criterio 2).

export function peakAbandonment(counts: number[]): number | null {
  let peak: number | null = null;
  let largest = 0;
  for (let index = 0; index < counts.length; index++) {
    if (counts[index] > largest) {
      largest = counts[index];
      peak = index;
    }
  }
  return peak;
}
