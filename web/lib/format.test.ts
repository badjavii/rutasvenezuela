import { describe, expect, it } from "vitest";
import { formatBolivars, formatDate, formatDuration, formatNumber, formatTime } from "./format";

describe("formatBolivars", function describeBolivars() {
  it("usa punto de miles, coma decimal y dos decimales", function bolivars() {
    expect(formatBolivars(1572.5)).toBe("Bs. 1.572,50");
    expect(formatBolivars(334634.5)).toBe("Bs. 334.634,50");
    expect(formatBolivars(0)).toBe("Bs. 0,00");
  });
});

describe("formatNumber", function describeNumber() {
  it("separa los miles con punto", function numbers() {
    expect(formatNumber(8412)).toBe("8.412");
    expect(formatNumber(96)).toBe("96");
  });
});

describe("formatDuration", function describeDuration() {
  it("muestra horas y minutos a partir de minutos", function duration() {
    expect(formatDuration(200)).toBe("3 h 20 min");
    expect(formatDuration(120)).toBe("2 h");
    expect(formatDuration(45)).toBe("45 min");
  });

  it("dice que no hay dato cuando la ruta dinámica lo dejó en blanco", function missing() {
    expect(formatDuration(null)).toBe("Sin dato");
  });
});

describe("formatDate", function describeDate() {
  it("muestra día, mes y año", function dates() {
    expect(formatDate("2026-11-15")).toBe("15/11/2026");
    expect(formatDate("2026-11-02T08:12:00")).toBe("02/11/2026");
  });
});

describe("formatTime", function describeTime() {
  it("usa el reloj de 12 horas con a. m. y p. m.", function times() {
    expect(formatTime("08:00")).toBe("8:00 a. m.");
    expect(formatTime("21:00:00")).toBe("9:00 p. m.");
    expect(formatTime("12:00")).toBe("12:00 p. m.");
    expect(formatTime("00:30")).toBe("12:30 a. m.");
  });
});
