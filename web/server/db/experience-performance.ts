/**
 * @file experience-performance.ts
 * @author Valeria Loreto
 * @brief Consulta paginada de RP-2 con el rol de la sesión.
 */
import "server-only";
import { parseListParams, type RawSearchParams } from "@/server/lists";
import { withActor, type DatabaseClient } from "./actor";
import type { Session } from "./session";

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
  async function load(client: DatabaseClient) {
    const result = await client.query(`
      WITH resultados AS MATERIALIZED (
        SELECT * FROM rutasvzla.fn_desempeno_experiencias()
        WHERE strpos(lower(titulo),lower($1)) > 0
      ), pagina AS (
        SELECT * FROM resultados ORDER BY ${order} LIMIT $2 OFFSET $3
      )
      SELECT (SELECT count(*)::integer FROM resultados) AS total,
             coalesce(jsonb_agg(to_jsonb(pagina) ORDER BY ${order}), '[]'::jsonb) AS items
      FROM pagina`, [params.query, params.limit, params.offset]);
    return { params, total: Number(result.rows[0].total), items: result.rows[0].items as PerformanceRow[] };
  }
  return withActor(session, load);
}
