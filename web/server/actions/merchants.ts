/**
 * @file merchants.ts
 * @author Valeria Loreto
 * @brief Validación de formularios y autorización de cambios en comercios.
 */
"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { merchantFields, merchantsPath } from "@/lib/merchants";
import { decodeEntry, type ScheduleEntry } from "@/lib/schedule";
import type { FormState } from "@/lib/form-state";
import { requireViewSession } from "@/server/authenticated-view";
import { deleteMerchant, saveMerchant } from "@/server/db/merchants";

function failure(error: unknown): FormState {
  let message = "No se pudo completar el cambio. Actualiza el listado e inténtalo de nuevo.";
  if (error instanceof Error && "code" in error) {
    if (error.code === "P0002") message = "Este comercio ya no está registrado.";
    if (error.code === "22003" || error.code === "22P02" || error.code === "22023") message = "Revisa el aforo y las coordenadas.";
    if (error.message.startsWith("RR-119:")) message = "Dos franjas del mismo día se solapan.";
    if ("constraint" in error) {
      switch (error.constraint) {
        case "pk_comercio": message = "Ya existe un comercio con ese RIF."; break;
        case "uq_comercio_razon_social": message = "Ya existe un comercio con esa razón social."; break;
        case "ck_ubicacion_geografica_latitud":
        case "ck_ubicacion_geografica_longitud": message = "Revisa los límites de latitud y longitud."; break;
        case "ck_comercio_aforo": message = "El aforo debe ser un entero positivo."; break;
        case "ck_comercio_categoria": message = "Selecciona una categoría comercial."; break;
        case "pk_disponible": message = "Hay una franja repetida en el horario."; break;
        case "ck_horario_intervalo": message = "La hora de cierre debe ser posterior a la apertura."; break;
        case "horario_comercio_reservado": message = "El nuevo horario debe cubrir las reservas asociadas."; break;
        case "fk_promueve_comercio":
        case "fk_incluye_comercio_comercio": message = "El comercio está vinculado a una experiencia."; break;
        case "fk_reserva_comercio_comercio":
        case "fk_valida_cuenta": message = "El comercio tiene credenciales asociadas."; break;
      }
    }
  }
  return { status: "error", message, fieldErrors: {} };
}

export async function submitMerchant(id: number | null, _state: FormState, form: FormData): Promise<FormState> {
  const session = await requireViewSession(["rol_administrador"]);
  const values: Record<string,string> = {};
  const fieldErrors: Record<string,string> = {};
  for (const [key,,limit] of merchantFields) {
    const input = form.get(key);
    let value = "";
    if (typeof input === "string") value = input.trim();
    values[key] = value;
    if (!value || value.length>limit) fieldErrors[key] = "Revisa este campo.";
  }
  const schedule: ScheduleEntry[] = [];
  for (const item of form.getAll("horarios")) {
    if (typeof item === "string") {
      const entry = decodeEntry(item,true);
      if (entry) { schedule.push(entry); continue; }
    }
    fieldErrors.horarios = "Revisa la hora de apertura y cierre.";
  }
  if (!schedule.length) fieldErrors.horarios = "Marca al menos un día con horario de atención.";
  const password = form.get("password");
  if (typeof password !== "string" || (id === null && !password) || Buffer.byteLength(password)>72)
    fieldErrors.password = "Escribe una contraseña de hasta 72 bytes.";
  if (Object.keys(fieldErrors).length || typeof password !== "string")
    return { status: "error", message: "Revisa los campos indicados.", fieldErrors, values };
  try { await saveMerchant(session,id,values,schedule,password || null); }
  catch (error) { return { ...failure(error), values }; }
  revalidatePath(merchantsPath);
  redirect(merchantsPath);
}

export async function removeMerchant(id: number): Promise<FormState> {
  const session = await requireViewSession(["rol_administrador"]);
  try { await deleteMerchant(session,id); }
  catch (error) { return failure(error); }
  revalidatePath(merchantsPath);
  return { status: "ok", message: "Se eliminó el comercio.", fieldErrors: {} };
}
