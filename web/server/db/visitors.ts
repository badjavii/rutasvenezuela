/**
 * @file visitors.ts
 * @author Valeria Loreto
 * @brief Acceso a las rutinas de visitantes en el contexto de la cuenta autenticada.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
import "server-only";
import { visitorFields, type Visitor } from "@/lib/visitors";
import { parseListParams, type RawSearchParams } from "@/server/lists";
import { withActor, type DatabaseClient } from "./actor";
import type { Session } from "./session";
import { itemsOf } from "./rows";

export async function listVisitors(session: Session, raw: RawSearchParams) {
  const params = parseListParams(raw, { sortable: ["cedula_pasaporte","nombres","apellidos","pais_origen"],
    defaultSort: "apellidos", pageSize: 10 });
  const order = `${params.sort} ${params.direction}, id_cuenta`;
  // Dos consultas sin subconsultas en el SELECT ni WITH: el total y la página.
  const matches = `FROM rutasvzla.fn_visitantes_admin() v
        WHERE strpos(lower(concat_ws(' ',v.cedula_pasaporte,v.nombres,v.apellidos,v.pais_origen)),lower($1))>0`;
  async function list(client: DatabaseClient) {
    const total = await client.query(`SELECT count(*)::integer AS total ${matches}`, [params.query]);
    const page = await client.query(`SELECT to_jsonb(v) AS item ${matches} ORDER BY ${order} LIMIT $2 OFFSET $3`,
      [params.query,params.limit,params.offset]);
    return { params, total: Number(total.rows[0].total), items: itemsOf<Visitor>(page.rows) };
  }
  return withActor(session, list);
}

export async function findVisitor(session: Session, account: number): Promise<Visitor | null> {
  async function find(client: DatabaseClient) {
    const result = await client.query("SELECT * FROM rutasvzla.fn_visitantes_admin() WHERE id_cuenta=$1", [account]);
    return result.rows[0] as Visitor | undefined;
  }
  return (await withActor(session,find)) ?? null;
}

export async function saveVisitor(session: Session, account: number | null, values: Record<string,string>, password: string | null) {
  async function save(client: DatabaseClient) {
    const args: unknown[] = [account];
    for (const [field] of visitorFields) args.push(values[field]);
    args.push(password);
    await client.query("CALL rutasvzla.sp_guardar_visitante($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)",args);
  }
  await withActor(session,save);
}

export async function deleteVisitor(session: Session, account: number) {
  async function remove(client: DatabaseClient) {
    await client.query("CALL rutasvzla.sp_eliminar_visitante($1)", [account]);
  }
  await withActor(session,remove);
}
