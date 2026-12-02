import "server-only";

import { firstValue } from "@/server/lists";
import type { RawSearchParams } from "@/server/lists";

// Rango de fechas de inicio de los recorridos (VA-1, criterio 4), como lo envía un
// <input type="date">: AAAA-MM-DD. Una fecha vacía o que no existe no limita.

export interface DateRange {
  from: string;
  to: string;
  error: string;
}

const ISO_DATE = /^([0-9]{4})-([0-9]{2})-([0-9]{2})$/;

function parseDate(value: string): string {
  const match = ISO_DATE.exec(value);
  if (match === null) {
    return "";
  }
  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  const date = new Date(Date.UTC(year, month - 1, day));
  if (date.getUTCFullYear() !== year || date.getUTCMonth() !== month - 1 || date.getUTCDate() !== day) {
    return "";
  }
  return value;
}

export function parseDateRange(raw: RawSearchParams): DateRange {
  const from = parseDate(firstValue(raw.desde));
  const to = parseDate(firstValue(raw.hasta));
  let error = "";
  if (from !== "" && to !== "" && from > to) {
    error = "La fecha inicial es posterior a la final.";
  }
  return { from: from, to: to, error: error };
}
