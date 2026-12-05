/**
 * @file ar-anchor.ts
 * @author Javier Otero
 * @brief Contrato tipado entre la respuesta de HU-02 y la presentación V05.
 */
import type { Pose } from "./ar-model";

export interface ArAnchor {
  key: string;
  name: string;
  distance: number;
  altitude: number;
  radius: number;
  pose: Pose;
  resource: { path: string; format: string; description: string };
  links: string[];
}

function object(value: unknown): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new Error("Objeto de anclaje inválido.");
  }
  return value as Record<string, unknown>;
}
function text(row: Record<string, unknown>, key: string): string {
  const value = row[key];
  if (typeof value !== "string" || value.length === 0) throw new Error("Campo de anclaje inválido: " + key);
  return value;
}
function number(row: Record<string, unknown>, key: string): number {
  const value = row[key];
  if (typeof value !== "number" || !Number.isFinite(value)) throw new Error("Campo de anclaje inválido: " + key);
  return value;
}

/**
 * Transforma la respuesta JSON de PostgreSQL en el contrato de V05.
 * @param source - Fila devuelta por fn_recursos_3d_cercanos.
 * @returns Clave compuesta, distancia y parámetros originales del gestor.
 * @note No vuelve a calcular distancias, radio de activación ni autorizaciones.
 */
export function toArAnchor(source: unknown): ArAnchor {
  const row = object(source);
  const resource = object(row.recurso);
  const name = text(row,"nombre_hito");
  const latitude = number(row,"latitud");
  const longitude = number(row,"longitud");
  const altitude = number(row,"altitud_respecto_suelo");
  const key = JSON.stringify([text(row,"nombre_estado"),text(row,"nombre_municipio"),text(row,"nombre_parroquia"),name,latitude,longitude,altitude]);
  const links: string[] = [];
  if (!Array.isArray(row.hipervinculos)) throw new Error("Hipervínculos inválidos.");
  for (const link of row.hipervinculos) {
    if (typeof link !== "string") throw new Error("Hipervínculo inválido.");
    links.push(link);
  }
  return {
    key: key,
    name: name,
    distance: number(row,"distancia_m"),
    altitude: altitude,
    radius: number(row,"radio_activacion"),
    pose: {azimuth:number(row,"azimut"),inclination:number(row,"inclinacion"),rotation:number(row,"rotacion"),scale:number(row,"escala_visualizacion")},
    resource: {path:text(resource,"ruta_almacenamiento"),format:text(resource,"formato"),description:text(resource,"descripcion")},
    links: links
  };
}
