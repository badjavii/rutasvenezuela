// Valores cerrados del modelo, tal como los fijan los CHECK de database/01_tablas.
// Los formularios ofrecen solo estos; el gestor los vuelve a comprobar.

// ck_via_tipo (RR-102)
export const ROAD_TYPES = ["calle", "avenida", "bulevar", "caminería", "sendero", "puente", "otro"];

// ck_via_modo_modo (RR-102) y ck_ruta_dinamica_preferencia (RR-106)
export const TRAVEL_MODES = ["a pie", "bicicleta", "transporte público", "vehículo adaptado"];

// ck_via_estado (RR-102)
export const ROAD_STATUSES = ["habilitada", "cierre total por mantenimiento"];

// ck_parada_transporte_modalidad (RR-104)
export const STOP_MODALITIES = ["metro", "autobús", "embarcadero", "transporte por cable"];

// ck_parada_transporte_estado (RR-104)
export const STOP_STATUSES = ["activa", "en mantenimiento", "fuera de servicio"];

// ck_equipamiento_urbano_tipo (RR-105)
export const STOP_EQUIPMENT = [
  "techo o marquesina",
  "iluminación nocturna",
  "taquilla",
  "vigilancia",
  "estacionamiento de transferencia",
  "resguardo de bicicletas",
];

// Tipologías de servicio de HU-04 (criterio 1): la categoría comercial del comercio.
export const SERVICE_TYPOLOGIES = ["gastronómico", "sanitario", "alquiler de equipos"];

// Velocidades fijas por modo de transporte, en km/h (HU-04, criterio 5). El gestor
// calcula el tiempo; aquí solo se muestran en el selector y en la nota del cálculo.
export const MODE_SPEEDS: Record<string, number> = {
  "a pie": 5,
  bicicleta: 15,
  "transporte público": 20,
  "vehículo adaptado": 20,
};

// Primera letra en mayúscula para mostrar un valor guardado en minúsculas.
export function sentenceCase(value: string): string {
  if (value === "") {
    return value;
  }
  return value.charAt(0).toUpperCase() + value.slice(1);
}
