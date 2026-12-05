"use server";
/**
 * @file officials.ts
 * @author Valeria Loreto
 * @brief Acciones administrativas de V18 para guardar o eliminar funcionarios.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { officialFields, officialsPath } from "@/lib/officials";
import type { FormState } from "@/lib/form-state";
import { requireViewSession } from "@/server/authenticated-view";
import { saveOfficial, deleteOfficial } from "@/server/db/officials";

function failure(error: unknown): FormState {
  let message = "No se pudo completar el cambio. Actualiza el listado e inténtalo de nuevo.";
  if (error instanceof Error && "code" in error) {
    if (error.code === "23505") message = "Ya existe un funcionario con esa cédula.";
    if (error.code === "P0002") message = "Este funcionario ya no está registrado.";
    if (error.code === "23514" && error.message.startsWith("RR-90:"))
      message = "La nueva institución carece de competencia sobre una incidencia cerrada por este funcionario.";
    if ("constraint" in error) {
      if (error.constraint === "actividad_funcionario") message = "El funcionario verificó o cerró incidencias.";
      if (error.constraint === "fk_genera_cuenta") message = "Esta cuenta figura como autora de una incidencia.";
      if (error.constraint === "fk_pertenece_a_ente_publico") message = "La institución elegida ya no está disponible.";
    }
  }
  return { status: "error", message, fieldErrors: {} };
}

export async function submitOfficial(account: number | null, _state: FormState, form: FormData): Promise<FormState> {
  const session = await requireViewSession(["rol_administrador"]);
  const values: Record<string,string> = {};
  const fieldErrors: Record<string,string> = {};
  for (const [field,,limit] of officialFields) {
    const input = form.get(field);
    let value = "";
    if (typeof input === "string") value = input.trim();
    values[field] = value;
    if (!value || value.length>limit) fieldErrors[field] = "Revisa este campo.";
  }
  const password = form.get("password");
  if (typeof password !== "string" || (account === null && !password) || Buffer.byteLength(password)>72) {
    fieldErrors.password = "Escribe una contraseña de hasta 72 bytes.";
  }
  if (Object.keys(fieldErrors).length || typeof password !== "string")
    return { status: "error", message: "Revisa los campos indicados.", fieldErrors, values };
  try {
    await saveOfficial(session,account,values,password || null);
  } catch (error) {
    return { ...failure(error), values };
  }
  revalidatePath(officialsPath);
  redirect(officialsPath);
}

export async function removeOfficial(account: number): Promise<FormState> {
  const session = await requireViewSession(["rol_administrador"]);
  try {
    await deleteOfficial(session,account);
  } catch (error) {
    return failure(error);
  }
  revalidatePath(officialsPath);
  return { status: "ok", message: "Se eliminó el funcionario.", fieldErrors: {} };
}
