export interface Credential {
  codigo: string;
  fecha: string;
  monto: number;
  beneficiarios: number;
  estado: "emitido" | "vencido" | "canjeado" | "cancelado";
  destino: string;
  experiencia: string | null;
}

export interface CredentialOptions {
  destinations: { key: string[]; label: string }[];
  validators: { id: number; label: string; rif: string | null }[];
  promotions: [string, string][];
}

export interface Reservation {
  scheduled: string;
  amount: string;
  people: number;
  destination: string[];
  validator: number;
  promotion: string[] | null;
}

function field(form: FormData, name: string): string {
  const value = form.get(name);
  if (typeof value !== "string") return "";
  return value.trim();
}

function key(value: string): string[] | null {
  try {
    const parsed: unknown = JSON.parse(value);
    if (!Array.isArray(parsed)) return null;
    for (const part of parsed) {
      if (typeof part !== "string" || !part.length || part.length > 100) return null;
    }
    return parsed;
  } catch {
    return null;
  }
}

export function readReservation(form: FormData): Reservation | null {
  const destination = key(field(form, "destination"));
  const selected = field(form, "promotion");
  let promotion = null;
  if (selected) {
    promotion = key(selected);
    if (!promotion || promotion.length !== 2 || !/^\d{4}-\d{2}-\d{2}$/.test(promotion[1])) return null;
  }
  const scheduled = field(form, "scheduled");
  const amount = field(form, "amount");
  const people = Number(field(form, "people"));
  const validator = Number(field(form, "validator"));
  if (!destination || ![1, 4].includes(destination.length)) return null;
  if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(scheduled) || !/^\d{1,10}(\.\d{1,2})?$/.test(amount)) return null;
  if (!Number.isInteger(people) || people < 1 || people > 2147483647) return null;
  if (!Number.isInteger(validator) || validator < 1 || validator > 2147483647) return null;
  return { scheduled, amount, people, destination, validator, promotion };
}

export interface CredentialCheck {
  resultado: "inexistente" | "otro_aliado" | "ya_usada" | "cancelada" | "vencida" | "fuera_horario" | "anticipada" | "valida" | "canjeada";
  estado?: Credential["estado"];
  fecha?: string;
}

export interface CheckFormState {
  code: string;
  check?: CredentialCheck;
  error?: string;
}
