import "server-only";
import type { RouteKey } from "@/lib/route-links";
import type { RoutePromotion } from "@/lib/experiences";
import { withActor, type DatabaseClient } from "./actor";
import type { RawSearchParams } from "@/server/lists";
import { experienceListParams } from "@/server/experience-list";
import type { Session } from "./session";
import { itemsOf } from "./rows";
import type { Experience, ExperienceDetails, ExperienceInput, ExperienceOptions } from "@/lib/experiences";

export async function listExperiences(session: Session, raw: RawSearchParams) {
  const params = experienceListParams(raw);
  // La columna y la dirección provienen de las listas permitidas de experienceListParams.
  const order = `${params.sort} ${params.direction}, titulo, fecha_activacion`;
  // Dos consultas sin subconsultas en el SELECT ni WITH: el total y la página. Cada
  // experiencia (JSON) se abre en columnas con jsonb_to_record para filtrar y ordenar.
  const matches = `FROM rutasvzla.fn_mis_experiencias() AS e(value)
      CROSS JOIN LATERAL jsonb_to_record(value) AS fields(
        titulo text, fecha_activacion date, fecha_vencimiento date, precio_total numeric,
        porcentaje_descuento numeric, cupo_maximo integer, codigo_promocional text, guide jsonb)
      WHERE strpos(lower(concat_ws(' ', titulo, value->'route'->>2, codigo_promocional)), lower($1)) > 0
        AND CASE $2::text
              WHEN 'vigente' THEN (statement_timestamp() AT TIME ZONE 'America/Caracas')::date
                                  BETWEEN fecha_activacion AND fecha_vencimiento
              WHEN 'proxima' THEN fecha_activacion > (statement_timestamp() AT TIME ZONE 'America/Caracas')::date
              WHEN 'vencida' THEN fecha_vencimiento < (statement_timestamp() AT TIME ZONE 'America/Caracas')::date
              ELSE true END`;
  const period = params.filters?.vigencia ?? "";
  async function load(client: DatabaseClient) {
    const total = await client.query(`SELECT count(*)::integer AS total ${matches}`, [params.query, period]);
    const page = await client.query(`SELECT value AS item ${matches} ORDER BY ${order} LIMIT $3 OFFSET $4`,
      [params.query, period, params.limit, params.offset]);
    return { params, total: Number(total.rows[0].total), items: itemsOf<Experience>(page.rows) };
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
    // Primero si la ruta admite promociones; luego sus experiencias vigentes, sin subconsulta en el SELECT.
    const route = await client.query(`
      SELECT 1 FROM rutasvzla.fn_rutas_para_promociones() r
      WHERE (r.nombre_estado,r.nombre_municipio,r.nombre_ruta)=($1,$2,$3)`, [key.state,key.municipality,key.name]);
    if (!route.rows.length) return null;
    const promotions = await client.query(`
      SELECT to_jsonb(e) AS item FROM rutasvzla.fn_experiencias_vigentes($1,$2,$3) e
      ORDER BY e.titulo,e.fecha_activacion`, [key.state,key.municipality,key.name]);
    return itemsOf<RoutePromotion>(promotions.rows);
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
