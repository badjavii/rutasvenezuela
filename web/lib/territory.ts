/**
 * @file territory.ts
 * @brief Opciones de territorio y relaciones de estado con municipio.
 */
// Estados con sus municipios, como los devuelve el gestor para los selectores.

export interface TerritoryOption {
  state: string;
  municipalities: string[];
}

/**
 * Recupera los municipios asociados al estado elegido.
 */
export function municipalitiesOf(territories: TerritoryOption[], state: string): string[] {
  for (const territory of territories) {
    if (territory.state === state) {
      return territory.municipalities;
    }
  }
  return [];
}
