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

// Primera letra en mayúscula para mostrar un valor guardado en minúsculas.
export function sentenceCase(value: string): string {
  if (value === "") {
    return value;
  }
  return value.charAt(0).toUpperCase() + value.slice(1);
}
