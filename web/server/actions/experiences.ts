"use server";

import { redirect } from "next/navigation";
import { revalidatePath } from "next/cache";
import { currentSession } from "@/server/auth/cookie";
import { deleteExperience, registerExperience, updateExperience } from "@/server/db/experiences";
import type { FormState } from "@/lib/form-state";
import { readExperience, readExperienceDetails } from "@/lib/experiences";

async function partnerSession() {
  const session = await currentSession();
  if (!session) redirect("/entrar");
  if (session.role !== "rol_comercio" && session.role !== "rol_guia") redirect("/sin-permiso");
  return session;
}

export async function createExperience(_previous: string, form: FormData): Promise<string> {
  const session = await partnerSession();
  const data = readExperience(form);
  if (!data) return "Revisa los campos obligatorios y el formato de las cantidades.";
  if (data.end <= data.start) return "El vencimiento debe ser posterior a la activación.";
  if (!data.stops.length && !data.services.length) return "Incluye al menos un hito o un comercio.";
  try {
    await registerExperience(session, data);
  } catch (error) {
    if (error instanceof Error && "code" in error) {
      if (error.code === "23505") return "Ya existe ese título con la misma fecha de activación.";
      if (error.code === "42501") return "Tu cuenta no puede registrar esta experiencia.";
      if (error.code === "23503" || error.code === "23514") return "Revisa las cantidades y los vínculos. La ruta, los hitos y los servicios deben seguir disponibles.";
    }
    return "No se pudo registrar la experiencia. Inténtalo de nuevo.";
  }
  revalidatePath("/mis-experiencias");
  redirect("/mis-experiencias");
}

function changeError(error: unknown): string {
  if (error instanceof Error && "code" in error) {
    if ("constraint" in error && error.constraint === "fk_ampara_experiencia") {
      return "Ya se adquirió una credencial para esta experiencia. Debes conservarla.";
    }
    if ("constraint" in error && error.constraint === "ck_ampara_vigencia_cupo") {
      return "Las fechas y el cupo deben cubrir las credenciales que ya se adquirieron.";
    }
    if (error.code === "23505") return "Ya existe una experiencia con ese título y esa fecha de activación.";
    if (error.code === "42501") return "Esta experiencia ya no está disponible para tu cuenta. Actualiza la lista.";
    if (error.code === "23514") return "Revisa el precio, el cupo, el descuento y las fechas.";
  }
  return "No se pudo guardar el cambio. Actualiza la lista e inténtalo de nuevo.";
}

export async function editExperience(title: string, start: string, _previous: string, form: FormData): Promise<string> {
  const session = await partnerSession();
  const data = readExperienceDetails(form);
  if (!data) return "Revisa los campos obligatorios y el formato de las cantidades.";
  if (data.end <= data.start) return "El vencimiento debe ser posterior a la activación.";
  try {
    await updateExperience(session, title, start, data);
  } catch (error) {
    return changeError(error);
  }
  revalidatePath("/mis-experiencias");
  redirect("/mis-experiencias");
}

export async function removeExperience(title: string, start: string): Promise<FormState> {
  const session = await partnerSession();
  try {
    await deleteExperience(session, title, start);
  } catch (error) {
    return { status: "error", message: changeError(error), fieldErrors: {} };
  }
  revalidatePath("/mis-experiencias");
  return { status: "ok", message: "Se eliminó la experiencia.", fieldErrors: {} };
}
