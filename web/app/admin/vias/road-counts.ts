/**
 * @file road-counts.ts
 * @author Sebastián Armas
 * @brief Conteos de las pestañas de V16: vías y paradas.
 */
import type { RoadRow } from "@/components/views/roads/roads-views";

// Cada parada está en un solo tramo (esta_en), así que la suma por vía las cuenta una vez.
export function roadCounts(roads: RoadRow[]): { roads: number; stops: number } {
  let stops = 0;
  for (const road of roads) {
    stops += road.stops;
  }
  return { roads: roads.length, stops: stops };
}
