import { describe, expect, it } from "vitest";
import { decodeEntry, encodeEntry, expandSchedule, groupSchedule } from "./schedule";
import type { ScheduleEntry, ScheduleRow } from "./schedule";

describe("expandSchedule", function describeExpand() {
  it("convierte cada día marcado en una fila (dia, apertura, cierre)", function expands() {
    const rows: ScheduleRow[] = [
      { days: ["lunes", "martes"], opens: "05:30", closes: "21:00" },
      { days: ["sábado"], opens: "07:00", closes: "19:00" },
    ];
    expect(expandSchedule(rows)).toEqual([
      { day: "lunes", opens: "05:30", closes: "21:00" },
      { day: "martes", opens: "05:30", closes: "21:00" },
      { day: "sábado", opens: "07:00", closes: "19:00" },
    ]);
  });

  it("ordena por día de la semana y conserva dos franjas del mismo día", function sameDay() {
    const rows: ScheduleRow[] = [
      { days: ["miércoles"], opens: "14:00", closes: "18:00" },
      { days: ["lunes", "miércoles"], opens: "08:00", closes: "12:00" },
    ];
    expect(expandSchedule(rows)).toEqual([
      { day: "lunes", opens: "08:00", closes: "12:00" },
      { day: "miércoles", opens: "08:00", closes: "12:00" },
      { day: "miércoles", opens: "14:00", closes: "18:00" },
    ]);
  });

  it("descarta una franja sin días", function emptyRow() {
    expect(expandSchedule([{ days: [], opens: "08:00", closes: "12:00" }])).toEqual([]);
  });
});

describe("groupSchedule", function describeGroup() {
  it("agrupa los días que comparten horario, para editarlos como una franja", function groups() {
    const entries: ScheduleEntry[] = [
      { day: "sábado", opens: "07:00", closes: "19:00" },
      { day: "lunes", opens: "05:30", closes: "21:00" },
      { day: "martes", opens: "05:30", closes: "21:00" },
    ];
    expect(groupSchedule(entries)).toEqual([
      { days: ["lunes", "martes"], opens: "05:30", closes: "21:00" },
      { days: ["sábado"], opens: "07:00", closes: "19:00" },
    ]);
  });
});

describe("encodeEntry y decodeEntry", function describeCodec() {
  it("ida y vuelta de una fila del formulario", function roundTrip() {
    const entry: ScheduleEntry = { day: "miércoles", opens: "05:30", closes: "21:00" };
    expect(encodeEntry(entry)).toBe("miércoles|05:30|21:00");
    expect(decodeEntry("miércoles|05:30|21:00")).toEqual(entry);
  });

  it("rechaza días fuera de la lista y horas mal escritas", function rejects() {
    expect(decodeEntry("feriado|05:30|21:00")).toBeNull();
    expect(decodeEntry("lunes|5:30|21:00")).toBeNull();
    expect(decodeEntry("lunes|25:00|21:00")).toBeNull();
    expect(decodeEntry("lunes|05:30")).toBeNull();
  });
});
