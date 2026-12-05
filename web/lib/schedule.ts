// Horario semanal compartido por hitos (abre), paradas (funciona) y comercios
// (disponible). El modelo guarda una fila por día con su apertura y su cierre; el
// formulario agrupa los días que comparten horario en una franja. Que dos franjas del
// mismo día no se crucen (RR-77, RR-119) lo decide el gestor, no esta función.

export const WEEK_DAYS = ["lunes", "martes", "miércoles", "jueves", "viernes", "sábado", "domingo"] as const;

export type WeekDay = (typeof WEEK_DAYS)[number];

export interface ScheduleRow {
  days: WeekDay[];
  opens: string;
  closes: string;
}

export interface ScheduleEntry {
  day: WeekDay;
  opens: string;
  closes: string;
}

const TIME_PATTERN = /^([01][0-9]|2[0-3]):[0-5][0-9]$/;

function dayIndex(day: WeekDay): number {
  return WEEK_DAYS.indexOf(day);
}

function compareEntries(first: ScheduleEntry, second: ScheduleEntry): number {
  const byDay = dayIndex(first.day) - dayIndex(second.day);
  if (byDay !== 0) {
    return byDay;
  }
  return first.opens.localeCompare(second.opens);
}

export function expandSchedule(rows: ScheduleRow[]): ScheduleEntry[] {
  const entries: ScheduleEntry[] = [];
  for (const row of rows) {
    for (const day of row.days) {
      entries.push({ day: day, opens: row.opens, closes: row.closes });
    }
  }
  entries.sort(compareEntries);
  return entries;
}

export function groupSchedule(entries: ScheduleEntry[]): ScheduleRow[] {
  const sorted = entries.slice();
  sorted.sort(compareEntries);
  const rows: ScheduleRow[] = [];
  for (const entry of sorted) {
    let target: ScheduleRow | null = null;
    for (const row of rows) {
      if (row.opens === entry.opens && row.closes === entry.closes) {
        target = row;
      }
    }
    if (target === null) {
      rows.push({ days: [entry.day], opens: entry.opens, closes: entry.closes });
    } else {
      target.days.push(entry.day);
    }
  }
  return rows;
}

export function encodeEntry(entry: ScheduleEntry): string {
  return entry.day + "|" + entry.opens + "|" + entry.closes;
}

function isWeekDay(value: string): value is WeekDay {
  for (const day of WEEK_DAYS) {
    if (day === value) {
      return true;
    }
  }
  return false;
}

// Lee una fila que llega del formulario. Devuelve null si no tiene el formato esperado;
// la server action responde con un error de formato y no llama a la rutina.
export function decodeEntry(value: string, preciseTimes = false): ScheduleEntry | null {
  const parts = value.split("|");
  if (parts.length !== 3) {
    return null;
  }
  const [day, opens, closes] = parts;
  if (!isWeekDay(day)) {
    return null;
  }
  let pattern = TIME_PATTERN;
  if (preciseTimes) pattern = /^(?:24:00(?::00(?:\.0{1,6})?)?|(?:[01][0-9]|2[0-3]):[0-5][0-9](?::[0-5][0-9](?:\.[0-9]{1,6})?)?)$/;
  if (!pattern.test(opens) || !pattern.test(closes)) {
    return null;
  }
  return { day: day, opens: opens, closes: closes };
}

const DAY_SHORT: Record<WeekDay, string> = {
  lunes: "lun",
  martes: "mar",
  miércoles: "mié",
  jueves: "jue",
  viernes: "vie",
  sábado: "sáb",
  domingo: "dom",
};

function joinParts(parts: string[]): string {
  if (parts.length <= 1) {
    return parts.join("");
  }
  return parts.slice(0, -1).join(", ") + " y " + parts[parts.length - 1];
}

// Días de una franja en pocas letras para una tabla: «lun a vie», «sáb y dom».
export function summarizeDays(days: WeekDay[]): string {
  const sorted: WeekDay[] = [];
  for (const day of WEEK_DAYS) {
    if (days.includes(day)) {
      sorted.push(day);
    }
  }
  const parts: string[] = [];
  let start = 0;
  while (start < sorted.length) {
    let end = start;
    while (end + 1 < sorted.length && dayIndex(sorted[end + 1]) === dayIndex(sorted[end]) + 1) {
      end++;
    }
    if (end - start >= 2) {
      parts.push(DAY_SHORT[sorted[start]] + " a " + DAY_SHORT[sorted[end]]);
    } else {
      for (let index = start; index <= end; index++) {
        parts.push(DAY_SHORT[sorted[index]]);
      }
    }
    start = end + 1;
  }
  return joinParts(parts);
}
