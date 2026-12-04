"use server";

import { redirect } from "next/navigation";
import { revalidatePath } from "next/cache";
import { currentSession } from "@/server/auth/cookie";
import { acquireCredential, cancelCredential, checkCredential } from "@/server/db/credentials";
import { readReservation, type CheckFormState } from "@/lib/credentials";

async function visitorSession() {
  const session = await currentSession();
  if (!session) redirect("/entrar");
  if (session.role !== "rol_visitante") redirect("/sin-permiso");
  return session;
}

function errorMessage(error: unknown): string {
  if (error instanceof Error && "constraint" in error) {
    switch (error.constraint) {
      case "ck_credencial_fecha": return "Elige una fecha y hora futuras.";
      case "ck_credencial_hora_entera": return "Elige una hora en punto para la visita.";
      case "ck_credencial_horario": return "El destino está cerrado a esa hora. Elige otro horario.";
      case "ck_credencial_validador": return "Elige un guía o un comercio autorizado para este destino.";
      case "ck_credencial_promocion": return "La fecha o el número de beneficiarios quedan fuera de la promoción.";
      case "ck_credencial_destino": return "La promoción elegida no incluye este destino.";
      case "ck_credencial_cancelable": return "Solo puedes cancelar una credencial que siga emitida.";
    }
  }
  if (error instanceof Error && "code" in error && error.code === "42501") return "La credencial no está disponible para tu cuenta.";
  return "No se pudo completar la operación. Revisa los datos y vuelve a intentarlo.";
}

export async function reserve(_previous: string, form: FormData): Promise<string> {
  const session = await visitorSession();
  const data = readReservation(form);
  if (!data) return "Revisa los campos de la reserva.";
  try {
    await acquireCredential(session, data);
  } catch (error) {
    return errorMessage(error);
  }
  revalidatePath("/mis-credenciales");
  redirect("/mis-credenciales");
}

export async function processCredential(_previous: CheckFormState, form: FormData): Promise<CheckFormState> {
  const session = await currentSession();
  if (!session) redirect("/entrar");
  if (session.role !== "rol_comercio" && session.role !== "rol_guia") redirect("/sin-permiso");
  const raw = form.get("code");
  const operation = form.get("operation");
  if (typeof raw !== "string" || !raw.trim() || raw.trim().length > 30) {
    return { code: "", error: "Escribe un código de hasta 30 caracteres." };
  }
  const code = raw.trim();
  if (operation !== "validate" && operation !== "redeem") return { code, error: "Elige una operación válida." };
  try {
    const check = await checkCredential(session, code, operation);
    if (check.resultado === "canjeada") revalidatePath("/mis-credenciales");
    return { code, check };
  } catch {
    return { code, error: "No se pudo comprobar el resultado. Valida el código de nuevo para consultar su estado." };
  }
}

export async function cancel(code: string): Promise<string> {
  const session = await visitorSession();
  try {
    await cancelCredential(session, code);
  } catch (error) {
    return errorMessage(error);
  }
  revalidatePath("/mis-credenciales");
  redirect("/mis-credenciales");
}
