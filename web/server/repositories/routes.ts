/**
 * @file routes.ts
 * @author Sebastián Armas
 * @brief Explorar rutas por categoría y territorio (V02, HU-03).
 * @security Requiere una sesión validada por la capa de aplicación;
 * la identidad y la visibilidad de las rutas se comprueban en PostgreSQL.
 */
import "server-only";
import type { Session } from "../db/session";
import type { ExploreResult } from "@/components/views/explore-routes/explore-routes";
import type { TerritoryOption } from "@/lib/territory";
import type { ExploreCatalog, ExploreFilters, ExploreOrder } from "@/server/routes/explore-filters";
import { readFunction, textField } from "./routine";

/**
 * Lee las opciones de filtro del visitante: categorías y estados con sus municipios.
 * @param session - Sesión de visitante validada.
 * @see fn_categorias_explorar
 * @see fn_territorios_explorar
 */
export async function loadExploreCatalog(session: Session): Promise<ExploreCatalog> {
  const categories: string[] = [];
  for (const row of await readFunction(session, "SELECT * FROM rutasvzla.fn_categorias_explorar()", [])) {
    categories.push(textField(row, "denominacion"));
  }
  const territories: TerritoryOption[] = [];
  for (const row of await readFunction(session, "SELECT * FROM rutasvzla.fn_territorios_explorar()", [])) {
    const state = textField(row, "nombre_estado");
    let territory = territories[territories.length - 1];
    // El gestor ordena por estado: un estado nuevo abre su grupo.
    if (territory === undefined || territory.state !== state) {
      territory = { state: state, municipalities: [] };
      territories.push(territory);
    }
    territory.municipalities.push(textField(row, "nombre_municipio"));
  }
  return { categories: categories, territories: territories };
}

function numberOrNull(row: Record<string, unknown>, column: string): number | null {
  const value = row[column];
  if (value === null || value === undefined) {
    return null;
  }
  // PostgreSQL entrega NUMERIC como texto para no perder precisión.
  const parsed = Number(value);
  if (Number.isNaN(parsed)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

function textOrNull(row: Record<string, unknown>, column: string): string | null {
  if (row[column] === null || row[column] === undefined) {
    return null;
  }
  return textField(row, column);
}

function toResult(row: Record<string, unknown>): ExploreResult {
  let kind: ExploreResult["kind"] = "fija";
  if (textField(row, "tipo_ruta") === "dinámica") {
    kind = "dinámica";
  }
  return {
    key: { state: textField(row, "nombre_estado"), municipality: textField(row, "nombre_municipio"), name: textField(row, "nombre_ruta") },
    kind: kind,
    origin: textField(row, "origen"),
    matchingLandmarks: numberOrNull(row, "hitos_categoria") ?? 0,
    totalLandmarks: numberOrNull(row, "total_hitos") ?? 0,
    durationMinutes: numberOrNull(row, "duracion_estimada"),
    difficulty: textOrNull(row, "nivel_dificultad"),
    rating: numberOrNull(row, "calificacion_promedio"),
    evaluations: numberOrNull(row, "evaluaciones") ?? 0,
    creator: textOrNull(row, "creador"),
  };
}

const DIFFICULTY_RANK: Record<string, number> = { baja: 1, media: 2, alta: 3 };

// Valor de cada resultado para el orden elegido; los datos vacíos van al final.
function sortValue(result: ExploreResult, order: ExploreOrder): number {
  if (order === "calificacion") {
    if (result.rating === null) {
      return Number.POSITIVE_INFINITY;
    }
    return -result.rating;
  }
  if (order === "duracion") {
    return result.durationMinutes ?? Number.POSITIVE_INFINITY;
  }
  if (result.difficulty === null) {
    return Number.POSITIVE_INFINITY;
  }
  return DIFFICULTY_RANK[result.difficulty] ?? Number.POSITIVE_INFINITY;
}

/**
 * Lista las rutas fijas y dinámicas públicas con hitos de la categoría elegida.
 * @param session - Sesión de visitante validada.
 * @param filters - Filtro leído de la URL; sin filtro completo no se consulta.
 * @returns Resultados en el orden elegido; empates por nombre, como los da el gestor.
 * @see fn_listar_rutas
 */
export async function exploreRoutes(session: Session, filters: ExploreFilters): Promise<ExploreResult[]> {
  if (!filters.ready) {
    return [];
  }
  let municipality: string | null = filters.municipality;
  if (filters.scope === "estado") {
    municipality = null;
  }
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_listar_rutas($1, $2, $3)", [filters.category, filters.state, municipality]);
  const results = rows.map(toResult);
  function compare(left: ExploreResult, right: ExploreResult): number {
    const a = sortValue(left, filters.order);
    const b = sortValue(right, filters.order);
    if (a < b) {
      return -1;
    }
    if (a > b) {
      return 1;
    }
    return 0;
  }
  return results.sort(compare);
}
