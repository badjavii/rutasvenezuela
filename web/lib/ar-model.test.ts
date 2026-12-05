/**
 * @file ar-model.test.ts
 * @author Javier Otero
 * @brief Pruebas unitarias del visor y enlaces de V05.
 */
import { expect, it } from "vitest";
import { readFileSync } from "node:fs";
import { decodeDemoMesh, projectDemoMesh, safeInformationLink } from "./ar-model";

function modelProjection(): void {
  const document: unknown = JSON.parse(readFileSync(new URL("../public/models/demo.gltf", import.meta.url), "utf8"));
  const mesh = decodeDemoMesh(document);
  expect(mesh.vertices.length).toBe(8);
  expect(mesh.triangles.length).toBe(12);
  const pose = {azimuth:30,inclination:10,rotation:0,scale:1};
  const faces = projectDemoMesh(mesh,pose,0);
  expect(faces.length).toBe(12);
  expect(faces[0].points).not.toContain("NaN");
  expect(projectDemoMesh(mesh,pose,90)).not.toEqual(faces);
}
function invalidInput(): void {
  function invalidMesh(): void { decodeDemoMesh({asset:{version:"1.0"}}); }
  expect(invalidMesh).toThrow();
  expect(safeInformationLink("javascript:alert(1)")).toBeNull();
  expect(safeInformationLink("https://example.org/a")).toBe("https://example.org/a");
}
it("decodifica el recurso glTF real y proyecta sus triángulos", modelProjection);
it("rechaza documentos inválidos y enlaces ejecutables", invalidInput);
