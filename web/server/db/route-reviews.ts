import "server-only";
import type { RouteKey } from "@/lib/route-links";
import { reviewLabels, type RouteReview } from "@/lib/route-reviews";
import { parseListParams, type RawSearchParams } from "@/server/lists";
import { withActor, type DatabaseClient } from "./actor";
import type { Session } from "./session";
import { itemsOf } from "./rows";

export function reviewParams(raw: RawSearchParams) {
  return parseListParams({ ...raw, dir: raw.dir ?? "desc" }, {
    sortable: Object.keys(reviewLabels), defaultSort: "fecha_emision", pageSize: 10,
  });
}

export async function routeReviews(session: Session, key: RouteKey, raw: RawSearchParams) {
  const params = reviewParams(raw);
  // parseListParams admite solo columnas de reviewLabels y direcciones asc/desc.
  const order = `${params.sort} ${params.direction}, codigo_resena`;
  // Dos consultas sin subconsultas en el SELECT ni WITH: el total y la página.
  const matches = `FROM rutasvzla.fn_valoraciones_ruta($1,$2,$3) v
        WHERE strpos(lower(concat_ws(' ',v.autor,v.opinion_textual)),lower($4))>0`;
  async function read(client: DatabaseClient) {
    const total = await client.query(`SELECT count(*)::integer AS total ${matches}`,
      [key.state, key.municipality, key.name, params.query]);
    const page = await client.query(`SELECT to_jsonb(v) AS item ${matches} ORDER BY ${order} LIMIT $5 OFFSET $6`,
      [key.state, key.municipality, key.name, params.query, params.limit, params.offset]);
    return { params, items: itemsOf<RouteReview>(page.rows), total: Number(total.rows[0].total) };
  }
  try {
    return await withActor(session, read);
  } catch (error) {
    if (error instanceof Error && "code" in error && error.code === "P0002") return null;
    throw error;
  }
}
