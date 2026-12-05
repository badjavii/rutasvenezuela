/**
 * @file trips.ts
 * @author Sebastián Armas
 * @brief Mis recorridos V06 (HU-21): en curso, historial, pasos y fin del recorrido.
 * @security Requiere una sesión de visitante validada por la capa de aplicación; el
 * gestor resuelve el visitante y solo devuelve o cambia sus propios recorridos.
 */
import "server-only";
import { withActor } from "../db/actor";
import type { DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import type { ActiveTrip, TripHistoryRow } from "@/components/views/my-trips/my-trips-views";
import type { TripLandmark } from "@/components/views/my-trips/trip-progress";
import type { LandmarkKey } from "@/lib/landmark-key";
import { callProcedure, readFunction, textField } from "./routine";

export interface MyTrip extends TripHistoryRow {
  kind: "fija" | "dinámica";
  elapsedSeconds: number | null;
}

function twoDigits(value: number): string {
  return String(value).padStart(2, "0");
}

// node-postgres entrega TIMESTAMP sin zona como Date con la hora local del gestor; se
// devuelve como texto AAAA-MM-DD HH:MM:SS, el formato que usan las vistas.
function wallTime(value: unknown, column: string): string {
  if (typeof value === "string") {
    return value.slice(0, 19).replace("T", " ");
  }
  if (value instanceof Date && !Number.isNaN(value.getTime())) {
    return value.getFullYear() + "-" + twoDigits(value.getMonth() + 1) + "-" + twoDigits(value.getDate()) + " " +
      twoDigits(value.getHours()) + ":" + twoDigits(value.getMinutes()) + ":" + twoDigits(value.getSeconds());
  }
  throw new Error("Respuesta inesperada del gestor: " + column);
}

function wallTimeOrNull(value: unknown, column: string): string | null {
  if (value === null || value === undefined) {
    return null;
  }
  return wallTime(value, column);
}

function integer(value: unknown, column: string): number {
  const parsed = Number(value);
  if (value === null || value === undefined || typeof value === "boolean" || !Number.isInteger(parsed)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

function toTrip(row: Record<string, unknown>): MyTrip {
  let status: MyTrip["status"] = null;
  if (row.estado_recorrido === "completado" || row.estado_recorrido === "abandonado") {
    status = row.estado_recorrido;
  }
  let kind: MyTrip["kind"] = "fija";
  if (textField(row, "tipo_ruta") === "dinámica") {
    kind = "dinámica";
  }
  let elapsed: number | null = null;
  if (row.segundos_transcurridos !== null && row.segundos_transcurridos !== undefined) {
    elapsed = integer(row.segundos_transcurridos, "segundos_transcurridos");
  }
  return {
    id: integer(row.id_recorrido, "id_recorrido"),
    route: { state: textField(row, "nombre_estado"), municipality: textField(row, "nombre_municipio"), name: textField(row, "nombre_ruta") },
    startedAt: wallTime(row.fecha_hora_inicio, "fecha_hora_inicio"),
    finishedAt: wallTimeOrNull(row.fecha_hora_fin, "fecha_hora_fin"),
    status: status,
    passed: integer(row.pasos, "pasos"),
    total: integer(row.total_hitos, "total_hitos"),
    kind: kind,
    elapsedSeconds: elapsed,
  };
}

/**
 * Lista los recorridos del visitante, del más reciente al más antiguo (HU-21, criterios 5 a 7).
 * @param session - Sesión de visitante validada.
 * @see fn_consultar_mis_recorridos
 */
export async function loadMyTrips(session: Session): Promise<MyTrip[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_mis_recorridos()", []);
  return rows.map(toTrip);
}

function sameRoute(first: MyTrip, second: MyTrip): boolean {
  return first.route.state === second.route.state && first.route.municipality === second.route.municipality &&
    first.route.name === second.route.name;
}

// Fecha del recorrido anterior de la misma ruta (HU-21, criterio 7: repetir crea otro registro).
function previousTripDate(trip: MyTrip, trips: MyTrip[]): string | null {
  let found: string | null = null;
  for (const other of trips) {
    if (other.id !== trip.id && sameRoute(other, trip) && other.startedAt < trip.startedAt) {
      if (found === null || other.startedAt > found) {
        found = other.startedAt;
      }
    }
  }
  if (found === null) {
    return null;
  }
  return found.slice(0, 10);
}

function toLandmark(row: Record<string, unknown>): TripLandmark {
  return {
    key: {
      state: textField(row, "nombre_estado"),
      municipality: textField(row, "nombre_municipio"),
      parish: textField(row, "nombre_parroquia"),
      name: textField(row, "nombre_hito"),
    },
    order: integer(row.orden, "orden"),
    name: textField(row, "nombre_hito"),
    passedAt: wallTimeOrNull(row.fecha_hora_paso, "fecha_hora_paso"),
  };
}

/**
 * Arma los recorridos en curso con los hitos de su ruta y la hora de cada paso (criterio 3).
 * @param session - Sesión de visitante validada.
 * @param trips - Recorridos del visitante, leídos con loadMyTrips.
 * @see fn_consultar_mi_recorrido
 */
export async function loadActiveTrips(session: Session, trips: MyTrip[]): Promise<ActiveTrip[]> {
  const active: MyTrip[] = [];
  for (const trip of trips) {
    if (trip.status === null) {
      active.push(trip);
    }
  }
  if (active.length === 0) {
    return [];
  }
  async function operation(client: DatabaseClient): Promise<ActiveTrip[]> {
    const result: ActiveTrip[] = [];
    for (const trip of active) {
      const landmarks = await client.query("SELECT * FROM rutasvzla.fn_consultar_mi_recorrido($1)", [trip.id]);
      result.push({
        id: trip.id,
        route: trip.route,
        routeKind: trip.kind,
        visitor: "Cuenta " + session.accountId,
        startedAt: trip.startedAt,
        elapsedSeconds: trip.elapsedSeconds ?? 0,
        landmarks: (landmarks.rows as Record<string, unknown>[]).map(toLandmark),
        previousTripDate: previousTripDate(trip, trips),
        detour: null,
      });
    }
    return result;
  }
  return withActor(session, operation);
}

/**
 * Registra el paso por un hito de la ruta; la hora la pone el gestor (criterio 3).
 * @see sp_registrar_paso
 */
export async function passLandmark(session: Session, tripId: number, landmark: LandmarkKey): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_registrar_paso($1, $2, $3, $4, $5)", [
    tripId, landmark.state, landmark.municipality, landmark.parish, landmark.name,
  ]);
}

/**
 * Termina el recorrido como completado o abandonado; la hora de fin la pone el gestor (criterio 4).
 * @see sp_terminar_recorrido
 */
export async function finishTrip(session: Session, tripId: number, status: "completado" | "abandonado"): Promise<void> {
  await callProcedure(session, "CALL rutasvzla.sp_terminar_recorrido($1, $2)", [tripId, status]);
}
