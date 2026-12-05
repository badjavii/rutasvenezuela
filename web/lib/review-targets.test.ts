/**
 * @file review-targets.test.ts
 * @author Javier Otero
 * @brief Prueba unitaria del adaptador SQL a V06.
 */
import {expect,it} from "vitest";
import {toReviewTrip} from "./review-targets";
function fixture() {
  return {id_recorrido:17,fecha_hora_inicio:"2026-12-01T10:00:00",fecha_hora_fin:"2026-12-01T11:00:00",estado_recorrido:"abandonado",
    ruta:{nombre_estado:"Miranda",nombre_municipio:"Sucre",nombre_ruta:"R",elegible:false,codigo_resena:null},
    hitos:[{nombre_estado:"Miranda",nombre_municipio:"Sucre",nombre_parroquia:"P",nombre_hito:"H",elegible:true,codigo_resena:null}]};
}
function preserves():void {
  const trip=toReviewTrip(fixture());
  expect(trip.status).toBe("abandonado");
  expect(trip.route.eligible).toBe(false);
  expect(trip.landmarks[0]).toEqual({key:["Miranda","Sucre","P","H"],name:"H",eligible:true,previousCode:null});
}
function invalid():void {
  function wrongType():void {toReviewTrip({...fixture(),id_recorrido:"17"});}
  expect(wrongType).toThrow();
}
it("respeta la elegibilidad y las claves del gestor",preserves);
it("rechaza estructuras incorrectas",invalid);
