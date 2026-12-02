import "server-only";
import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";
import type { TerritoryOption } from "@/lib/territory";

export type { TerritoryOption };

// Filtros de Explorar rutas (V02, HU-03, criterio 1). La URL trae categoría, ámbito
// (municipio o estado), estado, municipio y orden; cada valor se acepta solo si está
// en el catálogo que devolvió el gestor, y la búsqueda corre solo con un filtro
// completo. El orden lo aplica la rutina; aquí solo se elige de una lista blanca.

export type TerritoryScope = "municipio" | "estado";

export type ExploreOrder = "calificacion" | "duracion" | "dificultad";

export interface ExploreCatalog {
  categories: string[];
  territories: TerritoryOption[];
}

export interface ExploreFilters {
  category: string;
  scope: TerritoryScope;
  state: string;
  municipality: string;
  order: ExploreOrder;
  ready: boolean;
}

const ORDERS: readonly ExploreOrder[] = ["calificacion", "duracion", "dificultad"];

function findTerritory(catalog: ExploreCatalog, state: string): TerritoryOption | null {
  for (const territory of catalog.territories) {
    if (territory.state === state) {
      return territory;
    }
  }
  return null;
}

function parseOrder(value: string): ExploreOrder {
  for (const order of ORDERS) {
    if (order === value) {
      return order;
    }
  }
  return "calificacion";
}

export function parseExploreFilters(raw: RawSearchParams, catalog: ExploreCatalog): ExploreFilters {
  let category = firstValue(raw.categoria);
  if (!catalog.categories.includes(category)) {
    category = "";
  }

  let scope: TerritoryScope = "municipio";
  if (firstValue(raw.ambito) === "estado") {
    scope = "estado";
  }

  let state = firstValue(raw.estado);
  const territory = findTerritory(catalog, state);
  if (territory === null) {
    state = "";
  }

  let municipality = firstValue(raw.municipio);
  if (scope === "estado" || territory === null || !territory.municipalities.includes(municipality)) {
    municipality = "";
  }

  let ready = category !== "" && state !== "";
  if (scope === "municipio" && municipality === "") {
    ready = false;
  }

  return {
    category: category,
    scope: scope,
    state: state,
    municipality: municipality,
    order: parseOrder(firstValue(raw.orden)),
    ready: ready,
  };
}
