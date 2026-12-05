import "server-only";
import type { RouteKey } from "@/lib/route-links";
import type { RoutePromotion } from "@/lib/experiences";
import { withActor, type DatabaseClient } from "./actor";
import type { Session } from "./session";
import type { Experience, ExperienceDetails, ExperienceInput, ExperienceOptions } from "@/lib/experiences";

export async function listExperiences(session: Session): Promise<Experience[]> {
  async function load(client: DatabaseClient): Promise<Experience[]> {
    const result = await client.query("SELECT value FROM rutasvzla.fn_mis_experiencias() AS value");
    const experiences: Experience[] = [];
    for (const row of result.rows) experiences.push(row.value);
    return experiences;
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
