import "server-only";
import type { RouteKey } from "@/lib/route-links";
import type { RoutePromotion } from "@/lib/experiences";
import { withActor, type DatabaseClient } from "./actor";
import type { RawSearchParams } from "@/server/lists";
import { experienceListParams } from "@/server/experience-list";
import type { Session } from "./session";
import type { Experience, ExperienceDetails, ExperienceInput, ExperienceOptions } from "@/lib/experiences";

export async function listExperiences(session: Session, raw: RawSearchParams) {
  const params = experienceListParams(raw);
  // La columna y la dirección provienen de las listas permitidas de experienceListParams.
  const order = `${params.sort} ${params.direction}, titulo, fecha_activacion`;
  async function load(client: DatabaseClient) {
    const result = await client.query(`
      WITH propias AS (
        SELECT value, fields.*, (statement_timestamp() AT TIME ZONE 'America/Caracas')::date AS hoy
        FROM rutasvzla.fn_mis_experiencias() AS e(value)
        CROSS JOIN LATERAL jsonb_to_record(value) AS fields(
          titulo text, fecha_activacion date, fecha_vencimiento date, precio_total numeric,
          porcentaje_descuento numeric, cupo_maximo integer, codigo_promocional text, guide jsonb)
      ), filtradas AS MATERIALIZED (
        SELECT * FROM propias
        WHERE strpos(lower(concat_ws(' ', titulo, value->'route'->>2, codigo_promocional)), lower($1)) > 0
          AND CASE $2::text
                WHEN 'vigente' THEN hoy BETWEEN fecha_activacion AND fecha_vencimiento
                WHEN 'proxima' THEN fecha_activacion > hoy
                WHEN 'vencida' THEN fecha_vencimiento < hoy
                ELSE true END
      ), pagina AS (
        SELECT * FROM filtradas ORDER BY ${order} LIMIT $3 OFFSET $4
      )
      SELECT (SELECT count(*)::integer FROM filtradas) AS total,
             coalesce(jsonb_agg(value ORDER BY ${order}), '[]'::jsonb) AS items FROM pagina
    `, [params.query, params.filters?.vigencia ?? "", params.limit, params.offset]);
    return { params, total: Number(result.rows[0].total), items: result.rows[0].items as Experience[] };
  }
  return withActor(session, load);
}

/** Resuelve enlaces directos aunque la edición quede fuera de la página o del filtro actual. */
export async function findExperience(session: Session, title: string, start: string): Promise<Experience | undefined> {
  async function load(client: DatabaseClient) {
    const result = await client.query(
      "SELECT value FROM rutasvzla.fn_mis_experiencias() AS e(value) WHERE value->>'titulo'=$1 AND value->>'fecha_activacion'=$2",
      [title, start],
    );
    return result.rows[0]?.value as Experience | undefined;
  }
  return withActor(session, load);
}

export async function promotionRoutes(session: Session): Promise<RouteKey[]> {
  async function load(client: DatabaseClient): Promise<RouteKey[]> {
    const result = await client.query(`
      SELECT nombre_estado AS state, nombre_municipio AS municipality, nombre_ruta AS name
      FROM rutasvzla.fn_rutas_para_promociones() ORDER BY nombre_estado, nombre_municipio, nombre_ruta`);
    return result.rows as RouteKey[];
  }
  return withActor(session, load);
}

export async function routePromotions(session: Session, key: RouteKey): Promise<RoutePromotion[] | null> {
  async function load(client: DatabaseClient): Promise<RoutePromotion[] | null> {
    const result = await client.query(`
      SELECT ARRAY(SELECT to_jsonb(e) FROM rutasvzla.fn_experiencias_vigentes(r.nombre_estado,r.nombre_municipio,r.nombre_ruta) e
                   ORDER BY e.titulo,e.fecha_activacion) AS promotions
      FROM rutasvzla.fn_rutas_para_promociones() r
      WHERE (r.nombre_estado,r.nombre_municipio,r.nombre_ruta)=($1,$2,$3)`, [key.state,key.municipality,key.name]);
    if (!result.rows.length) return null;
    return result.rows[0].promotions;
  }
  return withActor(session, load);
}

export async function experienceOptions(session: Session): Promise<ExperienceOptions> {
  async function load(client: DatabaseClient): Promise<ExperienceOptions> {
    const result = await client.query("SELECT rutasvzla.fn_opciones_experiencia() AS options");
    return result.rows[0].options;
  }
  return withActor(session, load);
}

export async function registerExperience(session: Session, data: ExperienceInput): Promise<void> {
  async function insert(client: DatabaseClient): Promise<void> {
    await client.query("CALL rutasvzla.sp_registrar_experiencia($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13)", [
      data.title,data.start,data.end,data.description,data.price,data.capacity,data.discount,data.code,data.merchant,
      JSON.stringify(data.guide),JSON.stringify(data.route),JSON.stringify(data.stops),JSON.stringify(data.services),
    ]);
  }
  await withActor(session, insert);
}

export async function updateExperience(session: Session, title: string, start: string, data: ExperienceDetails): Promise<void> {
  async function update(client: DatabaseClient): Promise<void> {
    await client.query("CALL rutasvzla.sp_modificar_experiencia($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)", [
      title, start, data.title, data.start, data.end, data.description, data.price, data.capacity, data.discount, data.code,
    ]);
  }
  await withActor(session, update);
}

export async function deleteExperience(session: Session, title: string, start: string): Promise<void> {
  async function remove(client: DatabaseClient): Promise<void> {
    await client.query("CALL rutasvzla.sp_eliminar_experiencia($1,$2)", [title, start]);
  }
  await withActor(session, remove);
}
