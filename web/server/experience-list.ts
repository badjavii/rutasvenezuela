/**
 * @file experience-list.ts
 * @brief Parámetros compartidos por la tabla de V11 y el retorno desde sus formularios.
 */
import { listHref } from "@/components/data-table/list-links";
import { firstValue, parseListParams, type RawSearchParams } from "./lists";

export const experiencesPath = "/mis-experiencias";
export const experienceLabels = {
  titulo: "Experiencia",
  fecha_activacion: "Activación",
  fecha_vencimiento: "Vencimiento",
  precio_total: "Precio total",
  porcentaje_descuento: "Descuento",
  cupo_maximo: "Cupo",
  codigo_promocional: "Código",
  guide: "Guía",
};

export function experienceListParams(raw: RawSearchParams) {
  const params = parseListParams({ ...raw, dir: raw.dir ?? "desc" }, {
    defaultSort: "fecha_activacion", sortable: Object.keys(experienceLabels), pageSize: 10,
  });
  const period = firstValue(raw.vigencia);
  if (["vigente", "proxima", "vencida"].includes(period)) params.filters = { vigencia: period };
  return params;
}

/** Reconstruye el destino local solo con los parámetros admitidos del listado. */
export function experienceReturnHref(form: FormData): string {
  const query = form.get("listQuery");
  if (typeof query !== "string" || !query) return experiencesPath;
  const raw = Object.fromEntries(new URLSearchParams(query));
  return listHref(experiencesPath, experienceListParams(raw), {});
}
