// duracion_estimada se guarda en minutos (INTEGER > 0, RR-106) y el formulario la
// pide en horas y minutos. Vacía significa sin dato: la ruta dinámica puede dejarla
// en blanco.
import { describe, expect, it } from "vitest";
import { joinDuration, splitDuration } from "./duration";

function splitsMinutes(): void {
  expect(splitDuration(200)).toEqual({ hours: "3", minutes: "20" });
  expect(splitDuration(45)).toEqual({ hours: "", minutes: "45" });
  expect(splitDuration(120)).toEqual({ hours: "2", minutes: "" });
  expect(splitDuration(null)).toEqual({ hours: "", minutes: "" });
}

function joinsHoursAndMinutes(): void {
  expect(joinDuration("3", "20")).toEqual({ ok: true, minutes: 200 });
  expect(joinDuration("", "45")).toEqual({ ok: true, minutes: 45 });
  expect(joinDuration(" 2 ", "")).toEqual({ ok: true, minutes: 120 });
}

function blankMeansNoData(): void {
  expect(joinDuration("", "")).toEqual({ ok: true, minutes: null });
}

function rejectsWhatIsNotADuration(): void {
  expect(joinDuration("1,5", "")).toEqual({ ok: false });
  expect(joinDuration("-1", "")).toEqual({ ok: false });
  expect(joinDuration("1", "60")).toEqual({ ok: false });
  expect(joinDuration("abc", "10")).toEqual({ ok: false });
  expect(joinDuration("1000", "")).toEqual({ ok: false });
}

function describeDuration(): void {
  it("separa minutos en horas y minutos para editar", splitsMinutes);
  it("une horas y minutos en minutos", joinsHoursAndMinutes);
  it("vacía es sin dato", blankMeansNoData);
  it("rechaza decimales, negativos, minutos de 60 o más y horas de cuatro cifras", rejectsWhatIsNotADuration);
}

describe("splitDuration y joinDuration", describeDuration);
