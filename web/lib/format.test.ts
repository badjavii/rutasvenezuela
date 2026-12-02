import { describe, expect, it } from "vitest";
import { formatBolivars, formatDate, formatDateTime, formatDistance, formatDuration, formatElapsed, formatNumber, formatPercent, formatRating, formatTime } from "./format";

function bolivars(): void {
  expect(formatBolivars(1572.5)).toBe("Bs. 1.572,50");
  expect(formatBolivars(334634.5)).toBe("Bs. 334.634,50");
  expect(formatBolivars(0)).toBe("Bs. 0,00");
}

function describeBolivars(): void {
  it("usa punto de miles, coma decimal y dos decimales", bolivars);
}

describe("formatBolivars", describeBolivars);

function numbers(): void {
  expect(formatNumber(8412)).toBe("8.412");
  expect(formatNumber(96)).toBe("96");
}

function describeNumber(): void {
  it("separa los miles con punto", numbers);
}

describe("formatNumber", describeNumber);

function duration(): void {
  expect(formatDuration(200)).toBe("3 h 20 min");
  expect(formatDuration(120)).toBe("2 h");
  expect(formatDuration(45)).toBe("45 min");
}

function missing(): void {
  expect(formatDuration(null)).toBe("Sin dato");
}

function describeDuration(): void {
  it("muestra horas y minutos a partir de minutos", duration);
  it("dice que no hay dato cuando la ruta dinámica lo dejó en blanco", missing);
}

describe("formatDuration", describeDuration);

function dates(): void {
  expect(formatDate("2026-11-15")).toBe("15/11/2026");
  expect(formatDate("2026-11-02T08:12:00")).toBe("02/11/2026");
}

function describeDate(): void {
  it("muestra día, mes y año", dates);
}

describe("formatDate", describeDate);

function times(): void {
  expect(formatTime("08:00")).toBe("8:00 a. m.");
  expect(formatTime("21:00:00")).toBe("9:00 p. m.");
  expect(formatTime("12:00")).toBe("12:00 p. m.");
  expect(formatTime("00:30")).toBe("12:30 a. m.");
}

function describeTime(): void {
  it("usa el reloj de 12 horas con a. m. y p. m.", times);
}

describe("formatTime", describeTime);

function ratings(): void {
  expect(formatRating(4.7)).toBe("4,7");
  expect(formatRating(4)).toBe("4,0");
  expect(formatRating(4.66)).toBe("4,7");
}

function missingRating(): void {
  expect(formatRating(null)).toBe("Sin evaluaciones");
}

function describeRating(): void {
  it("muestra la calificación con un decimal y coma", ratings);
  it("dice que no hay evaluaciones cuando la ruta no tiene", missingRating);
}

describe("formatRating", describeRating);

function shortDistances(): void {
  expect(formatDistance(0)).toBe("0 m");
  expect(formatDistance(350.4)).toBe("350 m");
  expect(formatDistance(999.4)).toBe("999 m");
}

function longDistances(): void {
  expect(formatDistance(999.6)).toBe("1 km");
  expect(formatDistance(1240)).toBe("1,2 km");
  expect(formatDistance(12345)).toBe("12,3 km");
}

function describeDistance(): void {
  it("muestra metros enteros por debajo de un kilómetro", shortDistances);
  it("pasa a kilómetros con un decimal desde 1 000 m", longDistances);
}

describe("formatDistance", describeDistance);

function percents(): void {
  expect(formatPercent(0.982)).toBe("98,2 %");
  expect(formatPercent(1)).toBe("100,0 %");
  expect(formatPercent(0)).toBe("0,0 %");
  expect(formatPercent(0.48734)).toBe("48,7 %");
}

function describePercent(): void {
  it("muestra una proporción como porcentaje con un decimal", percents);
}

describe("formatPercent", describePercent);

function dateTimes(): void {
  expect(formatDateTime("2026-11-02 08:12:00")).toBe("02/11/2026 8:12 a. m.");
  expect(formatDateTime("2026-11-02T15:31:09")).toBe("02/11/2026 3:31 p. m.");
}

function describeDateTime(): void {
  it("junta la fecha y la hora de un TIMESTAMP", dateTimes);
}

describe("formatDateTime", describeDateTime);

function elapsed(): void {
  expect(formatElapsed(5000)).toBe("0:00:05");
  expect(formatElapsed((1 * 3600 + 6 * 60 + 24) * 1000 + 999)).toBe("1:06:24");
  expect(formatElapsed(26 * 3600 * 1000)).toBe("26:00:00");
}

function elapsedNeverNegative(): void {
  expect(formatElapsed(-3000)).toBe("0:00:00");
}

function describeElapsed(): void {
  it("muestra horas, minutos y segundos transcurridos", elapsed);
  it("no muestra tiempo negativo si los relojes no coinciden", elapsedNeverNegative);
}

describe("formatElapsed", describeElapsed);
