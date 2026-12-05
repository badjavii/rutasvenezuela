import "server-only";
import { withActor, type DatabaseClient } from "./actor";
import type { Session } from "./session";
import type { Credential, CredentialCheck, CredentialOptions, Reservation } from "@/lib/credentials";

export function listCredentials(session: Session): Promise<Credential[]> {
  async function list(client: DatabaseClient) {
    const result = await client.query("SELECT c FROM rutasvzla.fn_mis_credenciales() c");
    const credentials: Credential[] = [];
    for (const row of result.rows) credentials.push(row.c);
    return credentials;
  }
  return withActor(session, list);
}

export function credentialOptions(session: Session): Promise<CredentialOptions> {
  async function options(client: DatabaseClient) {
    const result = await client.query("SELECT rutasvzla.fn_opciones_credencial() AS options");
    return result.rows[0].options as CredentialOptions;
  }
  return withActor(session, options);
}

export function acquireCredential(session: Session, data: Reservation): Promise<void> {
  async function acquire(client: DatabaseClient) {
    let promotion = null;
    if (data.promotion) promotion = JSON.stringify(data.promotion);
    await client.query("CALL rutasvzla.sp_adquirir_credencial($1,$2,$3,$4,$5,$6,NULL)", [
      data.scheduled, data.amount, data.people, JSON.stringify(data.destination), data.validator, promotion,
    ]);
  }
  return withActor(session, acquire);
}

export function cancelCredential(session: Session, code: string): Promise<void> {
  async function cancel(client: DatabaseClient) {
    await client.query("CALL rutasvzla.sp_cancelar_credencial($1)", [code]);
  }
  return withActor(session, cancel);
}

export function checkCredential(session: Session, code: string, operation: "validate" | "redeem"): Promise<CredentialCheck> {
  async function check(client: DatabaseClient) {
    let query = "SELECT rutasvzla.fn_validar_credencial($1) AS respuesta";
    if (operation === "redeem") query = "CALL rutasvzla.sp_canjear_credencial($1,NULL)";
    const result = await client.query(query, [code]);
    return result.rows[0].respuesta as CredentialCheck;
  }
  return withActor(session, check);
}
