// Croquis de la secuencia de una ruta (V04): lleva latitud y longitud a un recuadro,
// con el norte arriba y la misma escala en los dos ejes.
import { describe, expect, it } from "vitest";
import { projectPoints } from "./route-sketch";

const BOX = { width: 200, height: 200, padding: 10 };

function nothingToDraw(): void {
  expect(projectPoints([], BOX)).toEqual([]);
}

function aSinglePointGoesToTheCenter(): void {
  expect(projectPoints([{ latitude: 10.5, longitude: -66.9 }], BOX)).toEqual([{ x: 100, y: 100 }]);
  const same = { latitude: 10.5, longitude: -66.9 };
  expect(projectPoints([same, same], BOX)).toEqual([
    { x: 100, y: 100 },
    { x: 100, y: 100 },
  ]);
}

function northIsUpAndEastIsRight(): void {
  const points = projectPoints(
    [
      { latitude: 0, longitude: 0 },
      { latitude: 0, longitude: 1 },
      { latitude: 1, longitude: 0 },
    ],
    BOX,
  );
  expect(points[0].x).toBeCloseTo(10, 1);
  expect(points[0].y).toBeCloseTo(190, 1);
  expect(points[1].x).toBeCloseTo(190, 1);
  expect(points[1].y).toBeCloseTo(190, 1);
  expect(points[2].x).toBeCloseTo(10, 1);
  expect(points[2].y).toBeCloseTo(10, 1);
}

function keepsTheSameScaleOnBothAxes(): void {
  const wide = { width: 400, height: 200, padding: 10 };
  const points = projectPoints(
    [
      { latitude: 0, longitude: 0 },
      { latitude: 1, longitude: 0 },
    ],
    wide,
  );
  // Una línea norte-sur ocupa la altura útil y queda centrada a lo ancho.
  expect(points[0].x).toBeCloseTo(200, 1);
  expect(points[1].x).toBeCloseTo(200, 1);
  expect(points[0].y).toBeCloseTo(190, 1);
  expect(points[1].y).toBeCloseTo(10, 1);
}

function shrinksLongitudeAwayFromTheEquator(): void {
  // A 60° de latitud un grado de longitud mide la mitad que uno de latitud.
  const points = projectPoints(
    [
      { latitude: 60, longitude: 0 },
      { latitude: 60, longitude: 2 },
      { latitude: 61, longitude: 0 },
    ],
    BOX,
  );
  const east = points[1].x - points[0].x;
  const north = points[0].y - points[2].y;
  expect(east / north).toBeCloseTo(0.99, 1);
}

function describeProjectPoints(): void {
  it("no dibuja nada sin puntos", nothingToDraw);
  it("centra un punto solo o varios puntos iguales", aSinglePointGoesToTheCenter);
  it("pone el norte arriba y el este a la derecha", northIsUpAndEastIsRight);
  it("usa la misma escala en los dos ejes y centra el dibujo", keepsTheSameScaleOnBothAxes);
  it("acorta la longitud según la latitud", shrinksLongitudeAwayFromTheEquator);
}

describe("projectPoints", describeProjectPoints);
