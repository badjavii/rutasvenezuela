/**
 * @file merchants.ts
 * @author Valeria Loreto
 * @brief Consultas y operaciones de comercios en el contexto de la cuenta autenticada.
 */
import "server-only";
import type { Merchant, MerchantSummary } from "@/lib/merchants";
import type { ScheduleEntry } from "@/lib/schedule";
import { parseListParams, type RawSearchParams } from "@/server/lists";
import { withActor, type DatabaseClient } from "./actor";
import type { Session } from "./session";

export async function listMerchants(session: Session, raw: RawSearchParams) {
  const params = parseListParams(raw, { sortable: ["rif_juridico","razon_social","categoria_comercial","aforo"],
    defaultSort: "razon_social", pageSize: 10 });
  const order = `${params.sort} ${params.direction}, id_cuenta`;
  async function list(client: DatabaseClient) {
    const result = await client.query(`
      WITH coincidencias AS MATERIALIZED (
        SELECT id_cuenta,rif_juridico,razon_social,categoria_comercial,aforo FROM rutasvzla.fn_comercios_admin(NULL)
        WHERE strpos(lower(concat_ws(' ',rif_juridico,razon_social,categoria_comercial)),lower($1))>0
      ), pagina AS (SELECT * FROM coincidencias ORDER BY ${order} LIMIT $2 OFFSET $3)
      SELECT (SELECT count(*)::integer FROM coincidencias) AS total,
             coalesce(jsonb_agg(to_jsonb(pagina) ORDER BY ${order}),'[]') AS items FROM pagina`,
    [params.query,params.limit,params.offset]);
    const row = result.rows[0];
    return { params, total: Number(row.total), items: row.items as MerchantSummary[] };
  }
  return withActor(session,list);
}

export async function findMerchant(session: Session, id: number) {
  async function find(client: DatabaseClient) {
    const result = await client.query("SELECT * FROM rutasvzla.fn_comercios_admin($1)",[id]);
    return result.rows[0] as Merchant | undefined;
  }
  return withActor(session,find);
}

export async function saveMerchant(session: Session, id: number | null, value: Record<string,string>,
  schedule: ScheduleEntry[], password: string | null) {
  async function save(client: DatabaseClient) {
    await client.query("CALL rutasvzla.sp_guardar_comercio($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)",
      [id,value.rif_juridico,value.razon_social,value.categoria_comercial,value.aforo,value.permiso_sanitario,
       value.cuenta_bancaria,value.latitud,value.longitud,value.elevacion,JSON.stringify(schedule),password]);
  }
  await withActor(session,save);
}

export async function deleteMerchant(session: Session, id: number) {
  async function remove(client: DatabaseClient) { await client.query("CALL rutasvzla.sp_eliminar_comercio($1)",[id]); }
  await withActor(session,remove);
}
