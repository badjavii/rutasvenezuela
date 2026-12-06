/**
 * @file experience-performance.ts
 * @author Valeria Loreto
 * @brief Consulta paginada de RP-2 con el rol de la sesión.
 */
import "server-only";
import { parseListParams, type RawSearchParams } from "@/server/lists";
import { withActor, type DatabaseClient } from "./actor";
import type { Session } from "./session";
import { itemsOf } from "./rows";

export const performanceLabels = {
  titulo: "Experiencia",
  dias_restantes: "Días restantes",
  cupo_maximo: "Cupo máximo",
  cupos_canjeados: "Cupos canjeados",
  emitidas: "Emitidas",
  canjeadas: "Canjeadas",
  canceladas: "Canceladas",
  vencidas: "Vencidas",
  monto_abonado: "Total abonado",
};

export type PerformanceRow = {
  [key in Exclude<keyof typeof performanceLabels, "titulo">]: number;
} & { titulo: string; fecha_activacion: string };

export async function experiencePerformance(session: Session, raw: RawSearchParams) {
  const params = parseListParams(raw, {
    sortable: Object.keys(performanceLabels), defaultSort: "titulo", pageSize: 10,
  });
  // La columna viene de la lista de claves permitidas y la dirección de parseListParams.
  const order = `${params.sort} ${params.direction}, titulo, fecha_activacion`;
  // Dos consultas sin subconsultas en el SELECT ni WITH: el total y la página.
  const matches = "FROM rutasvzla.fn_desempeno_experiencias() d WHERE strpos(lower(d.titulo),lower($1)) > 0";
  async function load(client: DatabaseClient) {
    const total = await client.query(`SELECT count(*)::integer AS total ${matches}`, [params.query]);
    const page = await client.query(`SELECT to_jsonb(d) AS item ${matches} ORDER BY ${order} LIMIT $2 OFFSET $3`,
      [params.query, params.limit, params.offset]);
    return { params, total: Number(total.rows[0].total), items: itemsOf<PerformanceRow>(page.rows) };
  }
  return withActor(session, load);
}
