// Cálculos de presentación del reporte RP-3 (V21). El gestor entrega los conteos y los
// promedios de cada ruta; la vista arma la fila de totales y la escala del gráfico.
import { describe, expect, it } from "vitest";
import { axisTicks, completionRatio, routeFlowTotals } from "./route-flow";

function ratioOfCompleted(): void {
  expect(completionRatio(1103, 1284)).toBeCloseTo(0.859, 3);
  expect(completionRatio(0, 0)).toBeNull();
}

function totalsAcrossRoutes(): void {
  const totals = routeFlowTotals([
    { started: 10, completed: 6, abandoned: 2, rating: 4, safety: 3, evaluations: 3 },
    { started: 5, completed: 5, abandoned: 0, rating: 5, safety: 5, evaluations: 1 },
    { started: 2, completed: 0, abandoned: 1, rating: null, safety: null, evaluations: 0 },
  ]);
  expect(totals).toEqual({ routes: 3, started: 17, completed: 11, abandoned: 3, ongoing: 3, evaluations: 4, rating: 4.25, safety: 3.5 });
}

function totalsWithoutEvaluations(): void {
  const totals = routeFlowTotals([{ started: 4, completed: 1, abandoned: 1, rating: null, safety: null, evaluations: 0 }]);
  expect(totals.rating).toBeNull();
  expect(totals.safety).toBeNull();
  expect(totals.ongoing).toBe(2);
}

function niceTicks(): void {
  expect(axisTicks(1284)).toEqual([0, 500, 1000, 1500]);
  expect(axisTicks(214)).toEqual([0, 50, 100, 150, 200, 250]);
  expect(axisTicks(7)).toEqual([0, 2, 4, 6, 8]);
  expect(axisTicks(1000)).toEqual([0, 200, 400, 600, 800, 1000]);
  expect(axisTicks(1106)).toEqual([0, 250, 500, 750, 1000, 1250]);
  expect(axisTicks(0)).toEqual([0, 1]);
}

function describeRouteFlow(): void {
  it("la finalización es completados entre iniciados", ratioOfCompleted);
  it("suma las rutas y promedia todas sus evaluaciones", totalsAcrossRoutes);
  it("sin evaluaciones no hay promedio", totalsWithoutEvaluations);
  it("la escala usa pasos redondos que cubren el máximo", niceTicks);
}

describe("route flow", describeRouteFlow);
