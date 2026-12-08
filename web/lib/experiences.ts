export interface Experience {
  titulo: string;
  descripcion: string;
  fecha_activacion: string;
  fecha_vencimiento: string;
  precio_total: number;
  porcentaje_descuento: number;
  cupo_maximo: number;
  codigo_promocional: string | null;
  merchant: string;
  guide: string[];
  route: string[];
  stops: string[][];
  services: string[];
}

export interface ExperienceOptions {
  ownMerchant: string | null;
  ownGuide: string[] | null;
  merchants: { id: string; name: string }[];
  guides: string[][];
  routes: { key: string[]; stops: string[][] }[];
}

export type RoutePromotion = Pick<Experience,
  "titulo" | "fecha_activacion" | "descripcion" | "precio_total" | "porcentaje_descuento" | "cupo_maximo" | "codigo_promocional"
>;

export interface ExperienceDetails {
  title: string; start: string; end: string; description: string; price: string;
  capacity: number; discount: string; code: string | null;
}

export interface ExperienceInput extends ExperienceDetails {
  merchant: string;
  guide: string[]; route: string[]; stops: string[][]; services: string[];
}

function textField(form: FormData, name: string): string {
  const value = form.get(name);
  if (typeof value !== "string") return "";
  return value.trim();
}

function readKey(value: unknown, size: number): string[] | null {
  if (typeof value !== "string") return null;
  try {
    const parts: unknown = JSON.parse(value);
    if (!Array.isArray(parts) || parts.length !== size) return null;
    for (const item of parts) {
      if (typeof item !== "string" || !item || item.length > 100) return null;
    }
    return parts;
  } catch {
    return null;
  }
}

export function readExperienceDetails(form: FormData): ExperienceDetails | null {
  const title = textField(form, "title");
  const description = textField(form, "description");
  const start = textField(form, "start");
  const end = textField(form, "end");
  const price = textField(form, "price");
  const discount = textField(form, "discount");
  const capacity = Number(textField(form, "capacity"));
  const code = textField(form, "code");
  if (!title || title.length > 100 || !description || code.length > 30) return null;
  if (!/^\d{4}-\d\d-\d\d$/.test(start) || !/^\d{4}-\d\d-\d\d$/.test(end)) return null;
  if (!/^\d{1,10}(\.\d{1,2})?$/.test(price) || !/^\d{1,3}(\.\d{1,2})?$/.test(discount)) return null;
  if (!Number.isSafeInteger(capacity) || capacity < 1 || capacity > 2147483647) return null;
  return { title, description, start, end, price, discount, capacity, code: code || null };
}

export function readExperience(form: FormData): ExperienceInput | null {
  const details = readExperienceDetails(form);
  const guide = readKey(form.get("guide"), 2);
  const route = readKey(form.get("route"), 3);
  const merchant = textField(form, "merchant");
  if (!details || !guide || !route || !merchant || merchant.length > 30) return null;
  const stops: string[][] = [];
  for (const raw of form.getAll("stop")) {
    const key = readKey(raw, 4);
    if (!key) return null;
    stops.push(key);
  }
  const services: string[] = [];
  for (const raw of form.getAll("service")) {
    if (typeof raw !== "string" || !raw || raw.length > 30) return null;
    services.push(raw);
  }
  return { ...details, merchant, guide, route, stops, services };
}
