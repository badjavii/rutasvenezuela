/**
 * @file trips.ts
 * @author Sebastián Armas
 * @brief Mis recorridos V06 (HU-21 y VA-2): en curso con sus desvíos, historial, pasos y fin del recorrido.
 * @security Requiere una sesión de visitante validada por la capa de aplicación; el
 * gestor resuelve el visitante y solo devuelve o cambia sus propios recorridos.
 */
import "server-only";
import { withActor } from "../db/actor";
import type { DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import type { DetourOption, TripDetour, TripIncident } from "@/components/views/my-trips/detour-card";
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

function record(value: unknown, column: string): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return value as Record<string, unknown>;
}

function records(value: unknown, column: string): Record<string, unknown>[] {
  if (!Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  const found: Record<string, unknown>[] = [];
  for (const item of value) {
    found.push(record(item, column));
  }
  return found;
}

function toIncident(row: Record<string, unknown>): TripIncident | null {
  const listed = records(row.incidencias, "incidencias");
  if (listed.length === 0) {
    return null;
  }
  // El gestor ordena las activas antes que las preliminares.
  const first = listed[0];
  let status: TripIncident["status"] = "preliminar";
  if (first.estado === "activa") {
    status = "activa";
  }
  return {
    number: integer(first.numero, "incidencias.numero"),
    severity: textField(first, "severidad"),
    status: status,
    narrative: textField(first, "narrativa"),
    road: textField(row, "nombre_via"),
    segment: integer(row.numero_tramo, "numero_tramo"),
  };
}

function toOption(item: Record<string, unknown>): DetourOption {
  let incident: DetourOption["activeIncident"] = null;
  if (item.incidencia !== null && item.incidencia !== undefined) {
    const found = record(item.incidencia, "conectados.incidencia");
    incident = { number: integer(found.numero, "conectados.incidencia.numero"), narrative: textField(found, "narrativa") };
  }
  return {
    road: textField(item, "via"),
    segment: integer(item.tramo, "conectados.tramo"),
    activeIncident: incident,
    allowsMode: item.permite_modo === true,
    roadClosed: item.via_cerrada === true,
  };
}

// fn_desvios_ruta repite el tramo afectado en cada desvío propuesto; las incidencias y
// los tramos conectados van completos en cada fila, así que basta la primera.
function toDetours(rows: Record<string, unknown>[], modeFromRoute: boolean): TripDetour[] {
  const seen = new Set<string>();
  const detours: TripDetour[] = [];
  for (const row of rows) {
    const key = [row.estado_tramo, row.municipio_tramo, row.nombre_via, row.numero_tramo].join("\u0000");
    const incident = toIncident(row);
    if (!seen.has(key) && incident !== null) {
      seen.add(key);
      detours.push({
        incident: incident,
        mode: textField(row, "modo"),
        modeFromRoute: modeFromRoute,
        options: records(row.conectados, "conectados").map(toOption),
      });
    }
  }
  return detours;
}

function isNotFound(error: unknown): boolean {
  return typeof error === "object" && error !== null && "code" in error && error.code === "P0002";
}

// VA-2: en una ruta dinámica el gestor usa su preferencia; en una fija, el modo elegido.
// Si la ruta dejó de ser visible (una dinámica ajena que pasó a privada) no hay desvío
// que proponer; el punto de guardado deja seguir con los demás recorridos.
async function tripDetours(client: DatabaseClient, trip: MyTrip, mode: string): Promise<TripDetour[]> {
  let chosen: string | null = mode;
  if (trip.kind === "dinámica") {
    chosen = null;
  }
  await client.query("SAVEPOINT desvio");
  let rows: Record<string, unknown>[] = [];
  try {
    const result = await client.query("SELECT * FROM rutasvzla.fn_desvios_ruta($1, $2, $3, $4)", [
      trip.route.state, trip.route.municipality, trip.route.name, chosen,
    ]);
    rows = result.rows as Record<string, unknown>[];
  } catch (error) {
    if (!isNotFound(error)) {
      throw error;
    }
    await client.query("ROLLBACK TO SAVEPOINT desvio");
    return [];
  }
  await client.query("RELEASE SAVEPOINT desvio");
  return toDetours(rows, trip.kind === "dinámica");
}

/**
 * Arma los recorridos en curso con los hitos de su ruta, la hora de cada paso (criterio 3)
 * y los desvíos por incidencia de sus tramos (VA-2).
 * @param session - Sesión de visitante validada.
 * @param trips - Recorridos del visitante, leídos con loadMyTrips.
 * @param mode - Modo de transporte para el desvío de una ruta fija.
 * @see fn_consultar_mi_recorrido
 * @see fn_desvios_ruta
 */
export async function loadActiveTrips(session: Session, trips: MyTrip[], mode: string): Promise<ActiveTrip[]> {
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
        detours: await tripDetours(client, trip, mode),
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
