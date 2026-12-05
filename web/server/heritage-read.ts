/**
 * @file heritage-read.ts
 * @author Javier Otero
 * @brief Adaptadores de ficha patrimonial y semáforo de ruta.
 * @security Las rutinas filtran por visitante; los adaptadores no calculan permisos.
 */
import "server-only";
import type {Session} from "./db/session";
import type {HitoKey} from "./repositories/events";
import type {RouteKey} from "@/lib/route-links";
import {routeHref} from "@/lib/route-links";
import {getLandmarkProfile} from "./repositories/heritage";
import {routeSafety} from "./repositories/reports";
import {objectField,stringField,finiteField,booleanField,arrayField} from "@/lib/routine-fields";
import type {LandmarkProfileData} from "@/components/views/heritage/landmark-profile";
import type {SafetyResult,SafetyIncident} from "@/components/views/heritage/safety-panel";

/** @brief Adapta la ficha autorizada a V03 conservando rutas visibles. */
export async function loadLandmarkProfile(session:Session,key:HitoKey):Promise<LandmarkProfileData> {
  const row=await getLandmarkProfile(session,key);
  const location=objectField(row.ubicacion);
  const hours:string[]=[];
  for(const item of arrayField(row.horarios)) {
    const schedule=objectField(item);
    hours.push(stringField(schedule.dia_semana)+" · "+stringField(schedule.hora_apertura)+" – "+stringField(schedule.hora_cierre));
  }
  const events:LandmarkProfileData["events"]=[];
  for(const item of arrayField(row.eventos)) {
    const event=objectField(item);
    events.push({name:stringField(event.nombre_evento),date:stringField(event.fecha_inicio)});
  }
  const routes:LandmarkProfileData["routes"]=[];
  for(const item of arrayField(row.rutas)) {
    const route=objectField(item);
    const key={state:stringField(route.nombre_estado),municipality:stringField(route.nombre_municipio),name:stringField(route.nombre_ruta)};
    routes.push({name:key.name,kind:key.municipality+" · "+key.state,href:routeHref(key)});
  }
  return {name:stringField(row.nombre_hito),territory:key.state+" · "+key.municipality+" · "+key.parish,
    categories:arrayField(row.categorias).map(stringField),status:stringField(row.estado_operativo),description:stringField(row.descripcion),
    freeAccess:booleanField(row.libre_acceso),latitude:finiteField(location.latitud),longitude:finiteField(location.longitud),
    elevation:finiteField(location.elevacion),hours:hours,events:events,routes:routes};
}

/** @brief Adapta el nivel y las incidencias de VA-4 sin repetir los umbrales. */
export async function loadRouteSafety(session:Session,key:RouteKey):Promise<SafetyResult> {
  const row=await routeSafety(session,key);
  const level=row.nivel;
  if(level!=="verde" && level!=="amarillo" && level!=="rojo") throw new Error("Nivel de seguridad no reconocido.");
  let average:number|null=null;
  if(row.promedio_seguridad!==null) average=finiteField(row.promedio_seguridad);
  const incidents:SafetyIncident[]=[];
  for(const item of arrayField(row.incidencias_activas)) {
    const incident=objectField(item);
    incidents.push({id:finiteField(incident.numero_reporte),severity:stringField(incident.nivel_severidad),narrative:stringField(incident.narrativa_evento),detected:stringField(incident.fecha_hora_deteccion)});
  }
  return {level:level,average:average,count:finiteField(row.cantidad_valoraciones),incidents:incidents};
}
