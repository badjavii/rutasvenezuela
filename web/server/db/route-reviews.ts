import "server-only";
import type { RouteKey } from "@/lib/route-links";
import { reviewLabels, type RouteReview } from "@/lib/route-reviews";
import { parseListParams, type RawSearchParams } from "@/server/lists";
import { withActor, type DatabaseClient } from "./actor";
import type { Session } from "./session";

export function reviewParams(raw: RawSearchParams) {
  return parseListParams({ ...raw, dir: raw.dir ?? "desc" }, {
    sortable: Object.keys(reviewLabels), defaultSort: "fecha_emision", pageSize: 10,
  });
}

export async function routeReviews(session: Session, key: RouteKey, raw: RawSearchParams) {
  const params = reviewParams(raw);
  // parseListParams admite solo columnas de reviewLabels y direcciones asc/desc.
  const order = `${params.sort} ${params.direction}, codigo_resena`;
  async function read(client: DatabaseClient) {
    const result = await client.query(`
      WITH coincidencias AS MATERIALIZED (
        SELECT * FROM rutasvzla.fn_valoraciones_ruta($1,$2,$3)
        WHERE strpos(lower(concat_ws(' ',autor,opinion_textual)),lower($4))>0
      ), pagina AS (SELECT * FROM coincidencias ORDER BY ${order} LIMIT $5 OFFSET $6)
      SELECT (SELECT count(*)::integer FROM coincidencias) AS total,
             coalesce(jsonb_agg(to_jsonb(pagina) ORDER BY ${order}), '[]') AS items FROM pagina`,
      [key.state, key.municipality, key.name, params.query, params.limit, params.offset]);
    const row = result.rows[0];
    return { params, items: row.items as RouteReview[], total: Number(row.total) };
  }
  try {
    return await withActor(session, read);
  } catch (error) {
    if (error instanceof Error && "code" in error && error.code === "P0002") return null;
    throw error;
  }
}
