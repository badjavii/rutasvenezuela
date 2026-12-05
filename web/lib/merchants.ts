/**
 * @file merchants.ts
 * @author Valeria Loreto
 * @brief Campos y tipos compartidos de la administración de comercios.
 */
import type { ScheduleEntry } from "./schedule";

export const merchantsPath = "/admin/actores/comercios";
export const categories = ["gastronómico", "sanitario", "alquiler de equipos"];
export const merchantFields = [
  ["rif_juridico", "RIF jurídico", 30], ["razon_social", "Razón social", 100],
  ["categoria_comercial", "Categoría comercial", 30], ["aforo", "Aforo", 10],
  ["permiso_sanitario", "Permiso sanitario", 100], ["cuenta_bancaria", "Cuenta bancaria", 30],
  ["latitud", "Latitud", 12], ["longitud", "Longitud", 12], ["elevacion", "Elevación", 12],
] as const;
export type MerchantSummary = { id_cuenta: number; rif_juridico: string; razon_social: string; categoria_comercial: string; aforo: number };
export type Merchant = MerchantSummary & {
  permiso_sanitario: string; cuenta_bancaria: string; latitud: string; longitud: string; elevacion: string;
  horarios: ScheduleEntry[];
};

export function displayTime(time: string) {
  if (time.length === 8 && time.endsWith(":00")) return time.slice(0,5);
  return time;
}
