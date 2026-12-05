/**
 * @file ar-anchor.test.ts
 * @author Javier Otero
 * @brief Prueba unitaria del contrato SQL a presentación.
 */
import { expect, it } from "vitest";
import { toArAnchor } from "./ar-anchor";

function mapsResponse(): void {
  const row = {nombre_estado:"Distrito Capital",nombre_municipio:"Libertador",nombre_parroquia:"Catedral",nombre_hito:"Demo",
    latitud:10.5061,longitud:-66.9145,altitud_respecto_suelo:2,distancia_m:5.5,radio_activacion:25,azimut:30,inclinacion:0,rotacion:45,escala_visualizacion:1,
    recurso:{formato:"gltf",ruta_almacenamiento:"/models/demo.gltf",descripcion:"Muestra"},hipervinculos:["https://example.org"]};
  const anchor=toArAnchor(row);
  expect(anchor.name).toBe("Demo");
  expect(anchor.distance).toBe(5.5);
  expect(anchor.altitude).toBe(2);
  expect(anchor.pose).toEqual({azimuth:30,inclination:0,rotation:45,scale:1});
  expect(anchor.resource.path).toBe("/models/demo.gltf");
  expect(anchor.links).toEqual(["https://example.org"]);
  function invalid(): void {toArAnchor({...row,distancia_m:"5.5"});}
  expect(invalid).toThrow();
}
it("adapta los campos de PostgreSQL sin recalcular reglas",mapsResponse);
