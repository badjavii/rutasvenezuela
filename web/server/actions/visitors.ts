"use server";
/**
 * @file visitors.ts
 * @author Valeria Loreto
 * @brief Acciones administrativas de V18 para guardar o eliminar un visitante.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import type { FormState } from "@/lib/form-state";
import { visitorFields } from "@/lib/visitors";
import { requireViewSession } from "@/server/authenticated-view";
import { saveVisitor, deleteVisitor } from "@/server/db/visitors";

function failure(error: unknown): FormState {
  let message = "No se pudo completar el cambio. Actualiza la lista e inténtalo de nuevo.";
  if (error instanceof Error && "code" in error) {
    if (error.code === "23505") message = "Ya existe un visitante con esa cédula o pasaporte.";
    if (error.code === "P0002") message = "Este visitante ya no está registrado.";
    if (error.code === "23503") message = "Hay actividad asociada a esta cuenta.";
    if (error.code === "23503" && "constraint" in error && error.constraint === "actividad_visitante") message = error.message;
    if (error.code === "23514" || error.code === "22001" || error.code === "22023") message = "Revisa los datos del visitante.";
  }
  return { status: "error", message, fieldErrors: {} };
}

export async function submitVisitor(account: number | null, _state: FormState, form: FormData): Promise<FormState> {
  const session = await requireViewSession(["rol_administrador"]);
  const values: Record<string,string> = {};
  const fieldErrors: Record<string,string> = {};
  for (const [field,,limit] of visitorFields) {
    const input = form.get(field);
    let value = "";
    if (typeof input === "string") value = input.trim();
    values[field] = value;
    if (!value || value.length > limit) fieldErrors[field] = "Revisa este campo.";
  }
  const password = form.get("password");
  if (typeof password !== "string" || (account === null && !password) || Buffer.byteLength(password)>72) {
    fieldErrors.password = "Escribe una contraseña de hasta 72 bytes.";
  }
  if (Object.keys(fieldErrors).length || typeof password !== "string") {
    return { status: "error", message: "Revisa los campos indicados.", fieldErrors, values };
  }
  try {
    await saveVisitor(session,account,values,password || null);
  } catch (error) {
    return { ...failure(error), values };
  }
  revalidatePath("/admin/actores");
  redirect("/admin/actores");
}

export async function removeVisitor(account: number): Promise<FormState> {
  const session = await requireViewSession(["rol_administrador"]);
  try {
    await deleteVisitor(session,account);
  } catch (error) {
    return failure(error);
  }
  revalidatePath("/admin/actores");
  return { status: "ok", message: "Se eliminó el visitante.", fieldErrors: {} };
}
