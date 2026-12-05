/**
 * @file sample.ts
 * @author Javier Otero
 * @brief Objetivos ficticios de evaluación sobre el historial de muestra V06.
 * @note No son consultas reales, ni representan permisos de un usuario.
 */
import { HISTORY } from "../sample";
import type { ReviewTarget,ReviewTrip } from "@/lib/review-targets";
import { encodeKeyParts } from "@/lib/key-parts";

function landmark(name: string, parish: string, state: string, municipality: string, eligible: boolean, code: string | null): ReviewTarget {
  return {key:[state,municipality,parish,name],name:name,eligible:eligible,previousCode:code};
}

/** @brief Reutiliza los identificadores del historial de Sebastián; pasos de muestra. */
export function reviewTrips(): ReviewTrip[] {
  const result: ReviewTrip[] = [];
  for (const trip of HISTORY) {
    const routeKey = [trip.route.state,trip.route.municipality,trip.route.name];
    let code: string | null = null;
    if (trip.id === 101877) code = "MUESTRA-RUTA-101877";
    const route: ReviewTarget = {key:routeKey,name:trip.route.name,eligible:trip.status==="completado" && code===null,previousCode:code};
    const landmarks: ReviewTarget[] = [];
    if (trip.id === 101877 || trip.id === 118734) {
      const finished = trip.status !== null;
      landmarks.push(landmark("Plaza Bolívar","Catedral","Distrito Capital","Libertador",finished,null));
      let cathedralCode: string | null = null;
      if (trip.id === 101877) cathedralCode = "MUESTRA-HITO-101877";
      landmarks.push(landmark("Catedral de Caracas","Catedral","Distrito Capital","Libertador",finished && cathedralCode===null,cathedralCode));
      landmarks.push(landmark("Casa Natal del Libertador","Catedral","Distrito Capital","Libertador",finished,null));
      if (finished) landmarks.push(landmark("Panteón Nacional","Altagracia","Distrito Capital","Libertador",true,null));
    }
    if (trip.id === 98340) {
      landmarks.push(landmark("Plaza de Petare (ejemplo)","Petare","Miranda","Sucre",true,null));
      landmarks.push(landmark("Iglesia de Petare (ejemplo)","Petare","Miranda","Sucre",true,null));
    }
    if (trip.id === 109215 || trip.id === 95002) {
      for (let index=1;index<=trip.passed;index++) {
        landmarks.push(landmark("Hito de muestra "+index,"Parroquia de muestra",trip.route.state,trip.route.municipality,true,null));
      }
    }
    result.push({id:trip.id,startedAt:trip.startedAt,finishedAt:trip.finishedAt,status:trip.status,route:route,landmarks:landmarks});
  }
  return result;
}

/** @brief Localiza un objetivo exclusivamente en los fixtures de desarrollo. */
export function sampleTarget(tripId: number,kind: string,key: string[]): ReviewTarget | null {
  for (const trip of reviewTrips()) {
    if (trip.id !== tripId) continue;
    let targets = trip.landmarks;
    if (kind === "ruta") targets = [trip.route];
    for (const item of targets) if (encodeKeyParts(item.key) === encodeKeyParts(key)) return item;
  }
  return null;
}
