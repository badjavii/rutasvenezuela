/**
 * @file officials.ts
 * @author Valeria Loreto
 * @brief Consultas y escritura mediante rutinas en el contexto de la cuenta autenticada.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
import "server-only";
import type { InstitutionOption, Official } from "@/lib/officials";
import { firstValue, parseListParams, type RawSearchParams } from "@/server/lists";
import { withActor, type DatabaseClient } from "./actor";
import type { Session } from "./session";

export async function officialsPage(session: Session, raw: RawSearchParams) {
  const params = parseListParams(raw, { sortable: ["cedula_funcionario","nombre_funcionario","cargo","denominacion"],
    defaultSort: "nombre_funcionario", pageSize: 10 });
  const institution = firstValue(raw.institucion);
  if (institution) params.filters = { institucion: institution };
  const order = `${params.sort} ${params.direction}, id_cuenta`;
  async function read(client: DatabaseClient) {
    const result = await client.query(`
      WITH resultados AS MATERIALIZED (
        SELECT * FROM rutasvzla.fn_funcionarios_admin($1)
        WHERE strpos(lower(concat_ws(' ',cedula_funcionario,nombre_funcionario,cargo)),lower($2))>0
      ), pagina AS (SELECT * FROM resultados ORDER BY ${order} LIMIT $3 OFFSET $4)
      SELECT (SELECT count(*)::integer FROM resultados) AS total,
             coalesce(jsonb_agg(to_jsonb(pagina) ORDER BY ${order}),'[]') AS items,
             (SELECT coalesce(jsonb_agg(to_jsonb(e) ORDER BY e.denominacion),'[]')
              FROM rutasvzla.fn_instituciones_para_funcionarios() e) AS institutions FROM pagina`,
    [institution || null,params.query,params.limit,params.offset]);
    const row = result.rows[0];
    return { params, institution, items: row.items as Official[], institutions: row.institutions as InstitutionOption[],
      total: Number(row.total) };
  }
  return withActor(session,read);
}

export async function findOfficial(session: Session, id: number) {
  async function read(client: DatabaseClient) {
    const result = await client.query("SELECT * FROM rutasvzla.fn_funcionarios_admin(NULL) WHERE id_cuenta=$1",[id]);
    return result.rows[0] as Official | undefined;
  }
  return withActor(session,read);
}

export async function saveOfficial(session: Session, id: number | null, values: Record<string,string>, password: string | null) {
  async function save(client: DatabaseClient) {
    await client.query("CALL rutasvzla.sp_guardar_funcionario($1,$2,$3,$4,$5,$6)",
      [id,values.cedula_funcionario,values.nombre_funcionario,values.cargo,values.rif_institucional,password]);
  }
  await withActor(session,save);
}

export async function deleteOfficial(session: Session, id: number) {
  async function remove(client: DatabaseClient) {
    await client.query("CALL rutasvzla.sp_eliminar_funcionario($1)",[id]);
  }
  await withActor(session,remove);
}
