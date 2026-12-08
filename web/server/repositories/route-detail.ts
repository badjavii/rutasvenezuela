/**
 * @file route-detail.ts
 * @author Sebastián Armas
 * @brief Detalle de ruta V04: cabecera, secuencia, servicios (HU-04), paradas (HU-05),
 * tiempos reales (VA-1), guías (VA-3) e inicio de recorrido (HU-21).
 * @security Requiere una sesión de visitante validada por la capa de aplicación; la
 * identidad y la visibilidad de la ruta se comprueban en PostgreSQL (fn_ruta_visible).
 */
import "server-only";
import { withActor } from "../db/actor";
import type { DatabaseClient } from "../db/actor";
import type { Session } from "../db/session";
import type { RouteOverview, RouteStep } from "@/components/views/route-detail/route-detail";
import type { ServiceResult } from "@/components/views/route-detail/services-panel";
import type { RouteStop, StopIncident } from "@/components/views/route-detail/stops-panel";
import type { TimingLandmark, TimingSummary } from "@/components/views/route-detail/timing-panel";
import type { AssignedGuide } from "@/components/views/route-detail/guides-panel";
import type { GuideKey } from "@/lib/guide-key";
import type { DateRange } from "@/server/routes/date-range";
import { sentenceCase } from "@/lib/catalog-values";
import type { RouteKey } from "@/lib/route-links";
import { WEEK_DAYS, groupSchedule } from "@/lib/schedule";
import type { ScheduleEntry, WeekDay } from "@/lib/schedule";
import type { ServiceFilters } from "@/server/routes/service-filters";
import { readFunction, textField } from "./routine";

export interface RouteDetailData {
  overview: RouteOverview;
  steps: RouteStep[];
  stops: number;
}

// P0002: la ruta no existe o el visitante no la puede consultar; las dos responden igual.
function isNotFound(error: unknown): boolean {
  return typeof error === "object" && error !== null && "code" in error && error.code === "P0002";
}

function numberOrNull(value: unknown, column: string): number | null {
  if (value === null || value === undefined) {
    return null;
  }
  // PostgreSQL entrega NUMERIC como texto para no perder precisión.
  const parsed = Number(value);
  if (typeof value === "boolean" || Number.isNaN(parsed)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return parsed;
}

function textOrNull(row: Record<string, unknown>, column: string): string | null {
  if (row[column] === null || row[column] === undefined) {
    return null;
  }
  return textField(row, column);
}

function textList(value: unknown, column: string): string[] {
  if (!Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  const list: string[] = [];
  for (const item of value) {
    if (typeof item !== "string") {
      throw new Error("Respuesta inesperada del gestor: " + column);
    }
    list.push(item);
  }
  return list;
}

function objectList(value: unknown, column: string): Record<string, unknown>[] {
  if (!Array.isArray(value)) {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return value as Record<string, unknown>[];
}

function toStep(item: Record<string, unknown>, unavailable: Set<number>): RouteStep {
  const order = numberOrNull(item.orden, "pasos.orden") ?? 0;
  let kind: RouteStep["kind"] = "hito";
  let detail = "Hito";
  if (item.tipo === "parada") {
    kind = "parada";
    detail = "Parada";
    if (typeof item.modalidad === "string") {
      detail = "Parada · " + sentenceCase(item.modalidad);
    }
  }
  const latitude = numberOrNull(item.latitud, "pasos.latitud");
  const longitude = numberOrNull(item.longitud, "pasos.longitud");
  let position: RouteStep["position"] = null;
  if (latitude !== null && longitude !== null) {
    position = { latitude: latitude, longitude: longitude };
  }
  const name = textField(item, "nombre");
  let landmark: RouteStep["landmark"] = null;
  if (kind === "hito") {
    landmark = { state: textField(item, "estado"), municipality: textField(item, "municipio"), parish: textField(item, "parroquia"), name: name };
  }
  return {
    order: order,
    kind: kind,
    name: name,
    detail: detail,
    distanceFromPrevious: numberOrNull(item.distancia_m, "pasos.distancia_m"),
    position: position,
    unavailable: kind === "parada" && unavailable.has(order),
    landmark: landmark,
  };
}

/**
 * Lee la cabecera y la secuencia de una ruta. Las paradas que no se ofrecen para
 * transbordo (HU-05) se marcan como no disponibles con la misma regla de su pestaña.
 * @param session - Sesión de visitante validada.
 * @param key - Ruta elegida.
 * @returns null si la ruta no existe o el visitante no la puede consultar.
 * @see fn_detalle_ruta
 * @see fn_paradas_transbordo
 */
export async function loadRouteDetail(session: Session, key: RouteKey): Promise<RouteDetailData | null> {
  const values = [key.state, key.municipality, key.name];
  async function operation(client: DatabaseClient): Promise<RouteDetailData | null> {
    const detail = await client.query("SELECT * FROM rutasvzla.fn_detalle_ruta($1, $2, $3)", values);
    const stops = await client.query("SELECT * FROM rutasvzla.fn_paradas_transbordo($1, $2, $3)", values);
    const row = detail.rows[0] as Record<string, unknown> | undefined;
    if (row === undefined) {
      return null;
    }
    const unavailable = new Set<number>();
    for (const stop of stops.rows as Record<string, unknown>[]) {
      if (stop.disponible_transbordo !== true) {
        unavailable.add(numberOrNull(stop.orden, "orden") ?? 0);
      }
    }
    let kind: RouteOverview["kind"] = "fija";
    if (textField(row, "tipo_ruta") === "dinámica") {
      kind = "dinámica";
    }
    let bestStart = textOrNull(row, "mejor_horario_inicio");
    if (bestStart !== null) {
      bestStart = bestStart.slice(0, 5);
    }
    const guides: string[] = [];
    for (const rtn of textList(row.guias, "guias")) {
      guides.push("RTN " + rtn);
    }
    const steps: RouteStep[] = [];
    for (const item of objectList(row.pasos, "pasos")) {
      steps.push(toStep(item, unavailable));
    }
    return {
      overview: {
        key: key,
        kind: kind,
        categories: textList(row.categorias, "categorias"),
        durationMinutes: numberOrNull(row.duracion_estimada, "duracion_estimada"),
        bestStart: bestStart,
        difficulty: textOrNull(row, "nivel_dificultad"),
        rating: numberOrNull(row.calificacion_promedio, "calificacion_promedio"),
        ratingCount: numberOrNull(row.evaluaciones, "evaluaciones") ?? 0,
        guides: guides,
      },
      steps: steps,
      stops: stops.rows.length,
    };
  }
  try {
    return await withActor(session, operation);
  } catch (error) {
    if (isNotFound(error)) {
      return null;
    }
    throw error;
  }
}

function isWeekDay(value: unknown): value is WeekDay {
  return typeof value === "string" && (WEEK_DAYS as readonly string[]).includes(value);
}

function toSchedule(value: unknown): ServiceResult["schedule"] {
  const entries: ScheduleEntry[] = [];
  for (const item of objectList(value, "horario")) {
    if (!isWeekDay(item.dia) || typeof item.apertura !== "string" || typeof item.cierre !== "string") {
      throw new Error("Respuesta inesperada del gestor: horario");
    }
    entries.push({ day: item.dia, opens: item.apertura.slice(0, 5), closes: item.cierre.slice(0, 5) });
  }
  return groupSchedule(entries);
}

function toService(row: Record<string, unknown>): ServiceResult {
  let nearKind: ServiceResult["nearKind"] = "hito";
  if (textField(row, "tipo_punto") === "parada") {
    nearKind = "parada";
  }
  return {
    rif: textField(row, "rif_juridico"),
    name: textField(row, "razon_social"),
    near: textField(row, "punto_cercano"),
    nearKind: nearKind,
    schedule: toSchedule(row.horario),
    distance: numberOrNull(row.distancia_m, "distancia_m") ?? 0,
    minutes: numberOrNull(row.tiempo_min, "tiempo_min") ?? 0,
  };
}

/**
 * Lista los comercios de la tipología elegida a lo largo de la ruta (HU-04).
 * @param session - Sesión de visitante validada.
 * @param key - Ruta elegida.
 * @param filters - Filtro leído de la URL; sin la posición pedida no se consulta.
 * @returns Resultados ordenados por distancia, como los da el gestor.
 * @see fn_servicios_en_ruta
 */
export async function findRouteServices(session: Session, key: RouteKey, filters: ServiceFilters): Promise<ServiceResult[]> {
  if (filters.needsPosition) {
    return [];
  }
  let latitude: number | null = null;
  let longitude: number | null = null;
  if (filters.origin === "posicion" && filters.position !== null) {
    latitude = filters.position.latitude;
    longitude = filters.position.longitude;
  }
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_servicios_en_ruta($1, $2, $3, $4, $5, $6, $7)", [
    key.state, key.municipality, key.name, filters.typology, filters.mode, latitude, longitude,
  ]);
  return rows.map(toService);
}

/**
 * Inicia un recorrido de la ruta con el visitante de la sesión (HU-21).
 * @param session - Sesión de visitante validada.
 * @param key - Ruta elegida.
 * @returns Número del recorrido creado.
 * @see sp_iniciar_recorrido
 */
export async function startTrip(session: Session, key: RouteKey): Promise<number> {
  const rows = await readFunction(session, "CALL rutasvzla.sp_iniciar_recorrido($1, $2, $3, NULL)", [key.state, key.municipality, key.name]);
  const id = numberOrNull(rows[0]?.p_id_recorrido, "p_id_recorrido");
  if (id === null) {
    throw new Error("Respuesta inesperada del gestor: p_id_recorrido");
  }
  return id;
}

function booleanField(value: unknown, column: string): boolean {
  if (typeof value !== "boolean") {
    throw new Error("Respuesta inesperada del gestor: " + column);
  }
  return value;
}

function toIncident(item: Record<string, unknown>): StopIncident {
  let status: StopIncident["status"] = "preliminar";
  if (item.estado === "activa") {
    status = "activa";
  }
  return {
    number: numberOrNull(item.numero, "incidencias.numero") ?? 0,
    severity: textField(item, "severidad"),
    status: status,
    narrative: textField(item, "narrativa"),
    estimatedResolution: textField(item, "fecha_estimada"),
    road: textField(item, "via"),
    segment: numberOrNull(item.tramo, "incidencias.tramo") ?? 0,
    connected: booleanField(item.conectado, "incidencias.conectado"),
  };
}

function toStop(row: Record<string, unknown>): RouteStop {
  const incidents: StopIncident[] = [];
  for (const item of objectList(row.incidencias, "incidencias")) {
    incidents.push(toIncident(item));
  }
  return {
    order: numberOrNull(row.orden, "orden") ?? 0,
    code: textField(row, "codigo_terminal"),
    name: textField(row, "nombre_parada"),
    modality: textField(row, "modalidad"),
    road: textField(row, "nombre_via"),
    segment: numberOrNull(row.numero_tramo, "numero_tramo") ?? 0,
    status: textField(row, "estado_parada"),
    roadClosed: !booleanField(row.disponible_transbordo, "disponible_transbordo"),
    connectedSegments: numberOrNull(row.tramos_conectados, "tramos_conectados") ?? 0,
    incidents: incidents,
  };
}

/**
 * Lista las paradas de la secuencia con su estado y sus incidencias (HU-05).
 * @param session - Sesión de visitante validada.
 * @param key - Ruta elegida.
 * @see fn_paradas_transbordo
 */
export async function loadRouteStops(session: Session, key: RouteKey): Promise<RouteStop[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_paradas_transbordo($1, $2, $3)", [key.state, key.municipality, key.name]);
  return rows.map(toStop);
}

export interface RouteTiming {
  summary: TimingSummary;
  landmarks: TimingLandmark[];
}

const NO_TRIPS: RouteTiming = { summary: { started: 0, completed: 0, abandoned: 0 }, landmarks: [] };

/**
 * Lee los tiempos reales y los abandonos de la ruta en el rango (VA-1). El gestor da
 * el tiempo desde el hito anterior; la vista lo muestra como tiempo hasta el siguiente.
 * @param session - Sesión de visitante validada.
 * @param key - Ruta elegida.
 * @param range - Rango leído de la URL; con error no se consulta.
 * @see fn_tiempos_ruta
 */
export async function loadRouteTiming(session: Session, key: RouteKey, range: DateRange): Promise<RouteTiming> {
  if (range.error !== "") {
    return NO_TRIPS;
  }
  let from: string | null = null;
  if (range.from !== "") {
    from = range.from;
  }
  let to: string | null = null;
  if (range.to !== "") {
    to = range.to;
  }
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_tiempos_ruta($1, $2, $3, $4, $5)", [key.state, key.municipality, key.name, from, to]);
  if (rows.length === 0) {
    return NO_TRIPS;
  }
  const landmarks: TimingLandmark[] = [];
  for (let index = 0; index < rows.length; index++) {
    const row = rows[index];
    let minutesToNext: number | null = null;
    if (index + 1 < rows.length) {
      minutesToNext = numberOrNull(rows[index + 1].minutos_desde_anterior, "minutos_desde_anterior");
    }
    landmarks.push({
      order: numberOrNull(row.orden, "orden") ?? 0,
      name: textField(row, "nombre_hito"),
      passedRatio: (numberOrNull(row.porcentaje_paso, "porcentaje_paso") ?? 0) / 100,
      abandonedAfter: numberOrNull(row.abandonos, "abandonos") ?? 0,
      minutesToNext: minutesToNext,
    });
  }
  const first = rows[0];
  return {
    summary: {
      started: numberOrNull(first.total_recorridos, "total_recorridos") ?? 0,
      completed: numberOrNull(first.completados, "completados") ?? 0,
      abandoned: numberOrNull(first.abandonados, "abandonados") ?? 0,
    },
    landmarks: landmarks,
  };
}

function toGuide(row: Record<string, unknown>): AssignedGuide {
  return {
    key: { rtn: textField(row, "rtn"), license: textField(row, "codigo_licencia") },
    accreditation: textField(row, "acreditacion"),
    years: numberOrNull(row.anios_trayectoria, "anios_trayectoria") ?? 0,
    languages: textList(row.idiomas, "idiomas"),
    specialties: textList(row.especialidades, "especialidades"),
    hourlyRate: numberOrNull(row.tarifa_horaria, "tarifa_horaria") ?? 0,
  };
}

/**
 * Lista los guías adscritos a una ruta fija, con su tarifa (VA-3).
 * @param session - Sesión de visitante validada.
 * @param key - Ruta fija elegida.
 * @see fn_consultar_guias_ruta
 */
export async function loadRouteGuides(session: Session, key: RouteKey): Promise<AssignedGuide[]> {
  const rows = await readFunction(session, "SELECT * FROM rutasvzla.fn_consultar_guias_ruta($1, $2, $3)", [key.state, key.municipality, key.name]);
  return rows.map(toGuide);
}

/**
 * Contrata un guía adscrito para un día (VA-3).
 * @param session - Sesión de visitante validada.
 * @param key - Ruta fija elegida.
 * @param guide - Guía elegido.
 * @param date - Día del recorrido, AAAA-MM-DD.
 * @returns Número de la contratación que genera el gestor.
 * @see sp_contratar_guia
 */
export async function hireGuide(session: Session, key: RouteKey, guide: GuideKey, date: string): Promise<number> {
  const rows = await readFunction(session, "CALL rutasvzla.sp_contratar_guia($1, $2, $3, $4, $5, $6, NULL)", [
    guide.rtn, guide.license, key.state, key.municipality, key.name, date,
  ]);
  const id = numberOrNull(rows[0]?.p_nro_contratacion, "p_nro_contratacion");
  if (id === null) {
    throw new Error("Respuesta inesperada del gestor: p_nro_contratacion");
  }
  return id;
}
