/**
 * @file review-form.test.ts
 * @author Javier Otero
 * @brief Pruebas unitarias del contrato de formulario HU-22.
 */
import { expect, it } from "vitest";
import { parseReviewForm } from "./review-form";

function valid(): FormData {
  const data = new FormData();
  data.set("trip","101877");
  data.set("kind","hito");
  data.set("target",JSON.stringify(["Distrito Capital","Libertador","Catedral","Plaza Bolívar"]));
  data.set("experience","5");
  data.set("safety","4");
  data.set("opinion","Buena visita.");
  return data;
}
function accepts(): void {
  const result = parseReviewForm(valid());
  expect(result.errors).toEqual({});
  expect(result.draft).toEqual({tripId:101877,kind:"hito",key:["Distrito Capital","Libertador","Catedral","Plaza Bolívar"],experience:5,safety:4,opinion:"Buena visita."});
}
function rejects(): void {
  const data=valid();
  data.set("experience","6");
  data.set("safety","2.5");
  data.set("trip","1e3");
  data.set("target","[]");
  const result=parseReviewForm(data);
  expect(result.draft).toBeNull();
  expect(Object.keys(result.errors).sort()).toEqual(["experience","safety","target","trip"]);
}
function route(): void {
  const data=valid();
  data.set("kind","ruta");
  data.set("target",JSON.stringify(["Miranda","Sucre","Petare colonial"]));
  expect(parseReviewForm(data).draft?.kind).toBe("ruta");
}
it("acepta la clave compuesta y calificaciones enteras",accepts);
it("rechaza formatos inválidos sin consultar la base",rejects);
it("distingue las claves de ruta e hito",route);
