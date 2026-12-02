// duracion_estimada (INTEGER, en minutos) ↔ los campos de horas y minutos del
// formulario. Vacía significa sin dato. Que sea mayor que cero (RR-106) y obligatoria
// en la ruta fija (RR-107) lo decide el gestor.

export interface DurationFields {
  hours: string;
  minutes: string;
}

export type JoinedDuration = { ok: true; minutes: number | null } | { ok: false };

const HOURS_PATTERN = /^[0-9]{1,3}$/;
const MINUTES_PATTERN = /^[0-9]{1,2}$/;

export function splitDuration(total: number | null): DurationFields {
  if (total === null) {
    return { hours: "", minutes: "" };
  }
  const hours = Math.floor(total / 60);
  const minutes = total % 60;
  let hoursText = "";
  if (hours > 0) {
    hoursText = String(hours);
  }
  let minutesText = "";
  if (minutes > 0) {
    minutesText = String(minutes);
  }
  return { hours: hoursText, minutes: minutesText };
}

export function joinDuration(hoursText: string, minutesText: string): JoinedDuration {
  const hours = hoursText.trim();
  const minutes = minutesText.trim();
  if (hours === "" && minutes === "") {
    return { ok: true, minutes: null };
  }
  let total = 0;
  if (hours !== "") {
    if (!HOURS_PATTERN.test(hours)) {
      return { ok: false };
    }
    total += Number(hours) * 60;
  }
  if (minutes !== "") {
    if (!MINUTES_PATTERN.test(minutes) || Number(minutes) >= 60) {
      return { ok: false };
    }
    total += Number(minutes);
  }
  return { ok: true, minutes: total };
}
