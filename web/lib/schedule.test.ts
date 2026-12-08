import { describe, expect, it } from "vitest";
import { decodeEntry, encodeEntry, expandSchedule, groupSchedule, summarizeDays } from "./schedule";
import type { ScheduleEntry, ScheduleRow } from "./schedule";

function expands(): void {
  const rows: ScheduleRow[] = [
    { days: ["lunes", "martes"], opens: "05:30", closes: "21:00" },
    { days: ["sábado"], opens: "07:00", closes: "19:00" },
  ];
  expect(expandSchedule(rows)).toEqual([
    { day: "lunes", opens: "05:30", closes: "21:00" },
    { day: "martes", opens: "05:30", closes: "21:00" },
    { day: "sábado", opens: "07:00", closes: "19:00" },
  ]);
}

function sameDay(): void {
  const rows: ScheduleRow[] = [
    { days: ["miércoles"], opens: "14:00", closes: "18:00" },
    { days: ["lunes", "miércoles"], opens: "08:00", closes: "12:00" },
  ];
  expect(expandSchedule(rows)).toEqual([
    { day: "lunes", opens: "08:00", closes: "12:00" },
    { day: "miércoles", opens: "08:00", closes: "12:00" },
    { day: "miércoles", opens: "14:00", closes: "18:00" },
  ]);
}

function emptyRow(): void {
  expect(expandSchedule([{ days: [], opens: "08:00", closes: "12:00" }])).toEqual([]);
}

function describeExpand(): void {
  it("convierte cada día marcado en una fila (dia, apertura, cierre)", expands);
  it("ordena por día de la semana y conserva dos franjas del mismo día", sameDay);
  it("descarta una franja sin días", emptyRow);
}

describe("expandSchedule", describeExpand);

function groups(): void {
  const entries: ScheduleEntry[] = [
    { day: "sábado", opens: "07:00", closes: "19:00" },
    { day: "lunes", opens: "05:30", closes: "21:00" },
    { day: "martes", opens: "05:30", closes: "21:00" },
  ];
  expect(groupSchedule(entries)).toEqual([
    { days: ["lunes", "martes"], opens: "05:30", closes: "21:00" },
    { days: ["sábado"], opens: "07:00", closes: "19:00" },
  ]);
}

function sameOpeningOtherClosing(): void {
  const entries: ScheduleEntry[] = [
    { day: "lunes", opens: "08:00", closes: "12:00" },
    { day: "martes", opens: "08:00", closes: "17:00" },
  ];
  expect(groupSchedule(entries)).toEqual([
    { days: ["lunes"], opens: "08:00", closes: "12:00" },
    { days: ["martes"], opens: "08:00", closes: "17:00" },
  ]);
}

function describeGroup(): void {
  it("agrupa los días que comparten horario, para editarlos como una franja", groups);
  it("separa los días que abren a la misma hora pero cierran a otra", sameOpeningOtherClosing);
}

describe("groupSchedule", describeGroup);

function roundTrip(): void {
  const entry: ScheduleEntry = { day: "miércoles", opens: "05:30", closes: "21:00" };
  expect(encodeEntry(entry)).toBe("miércoles|05:30|21:00");
  expect(decodeEntry("miércoles|05:30|21:00")).toEqual(entry);
}

function rejects(): void {
  expect(decodeEntry("feriado|05:30|21:00")).toBeNull();
  expect(decodeEntry("lunes|5:30|21:00")).toBeNull();
  expect(decodeEntry("lunes|25:00|21:00")).toBeNull();
  expect(decodeEntry("lunes|05:30|24:00")).toBeNull();
  expect(decodeEntry("lunes|05:30|9:00")).toBeNull();
  expect(decodeEntry("lunes|05:30")).toBeNull();
  expect(decodeEntry("lunes|05:30|21:00|martes")).toBeNull();
}

function describeCodec(): void {
  function exactDatabaseTimes(): void {
    expect(decodeEntry("lunes|08:01:02.123456|24:00",true)).toEqual({ day: "lunes", opens: "08:01:02.123456", closes: "24:00" });
    expect(decodeEntry("lunes|08:01:65|24:00",true)).toBeNull();
    expect(decodeEntry("lunes|08:00|24:05",true)).toBeNull();
  }
  it("conserva la precisión de franjas existentes al editar un comercio", exactDatabaseTimes);
  it("ida y vuelta de una fila del formulario", roundTrip);
  it("rechaza días fuera de la lista, horas mal escritas y campos de más o de menos", rejects);
}

describe("encodeEntry y decodeEntry", describeCodec);

function collapsesRunsOfThreeOrMore(): void {
  expect(summarizeDays(["lunes", "martes", "miércoles", "jueves", "viernes"])).toBe("lun a vie");
  expect(summarizeDays(["lunes", "martes", "miércoles", "jueves", "viernes", "sábado", "domingo"])).toBe("lun a dom");
}

function listsShortRuns(): void {
  expect(summarizeDays(["sábado", "domingo"])).toBe("sáb y dom");
  expect(summarizeDays(["miércoles"])).toBe("mié");
  expect(summarizeDays(["lunes", "miércoles", "viernes"])).toBe("lun, mié y vie");
}

function mixesRunsInWeekOrder(): void {
  expect(summarizeDays(["sábado", "lunes", "martes", "miércoles"])).toBe("lun a mié y sáb");
  expect(summarizeDays([])).toBe("");
}

function describeSummarizeDays(): void {
  it("junta tres o más días seguidos con «a»", collapsesRunsOfThreeOrMore);
  it("enumera los días sueltos con coma e «y»", listsShortRuns);
  it("ordena los días de la semana y mezcla tramos", mixesRunsInWeekOrder);
}

describe("summarizeDays", describeSummarizeDays);
