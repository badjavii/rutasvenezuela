// Actividad de un guía (HU-29.4): rutas a las que está adscrito (sirve), experiencias
// que dirige (dirige), contrataciones (contrata_guia) y credenciales que validó
// (valida). Con cualquiera de ellas el gestor no elimina al guía; aquí solo se arma el
// texto de la tabla y el motivo que se muestra.

export interface GuideActivityCounts {
  routes: number;
  experiences: number;
  hires: number;
  validations: number;
}

export interface GuideActivity {
  summary: string;
  blockers: string | null;
}

interface Phrase {
  count: number;
  one: string;
  many: string;
  blockerOne: string;
  blockerMany: string;
}

function pick(count: number, one: string, many: string): string {
  if (count === 1) {
    return one;
  }
  return many;
}

function joinWithAnd(parts: string[]): string {
  if (parts.length <= 1) {
    return parts.join("");
  }
  return parts.slice(0, -1).join(", ") + " y " + parts[parts.length - 1];
}

export function guideActivity(counts: GuideActivityCounts): GuideActivity {
  const phrases: Phrase[] = [
    { count: counts.routes, one: "ruta", many: "rutas", blockerOne: "ruta adscrita", blockerMany: "rutas adscritas" },
    { count: counts.experiences, one: "experiencia", many: "experiencias", blockerOne: "experiencia que dirige", blockerMany: "experiencias que dirige" },
    { count: counts.hires, one: "contratación", many: "contrataciones", blockerOne: "contratación", blockerMany: "contrataciones" },
    { count: counts.validations, one: "credencial validada", many: "credenciales validadas", blockerOne: "credencial que validó", blockerMany: "credenciales que validó" },
  ];
  const summary: string[] = [];
  const blockers: string[] = [];
  for (const phrase of phrases) {
    if (phrase.count > 0) {
      summary.push(phrase.count + " " + pick(phrase.count, phrase.one, phrase.many));
      blockers.push(phrase.count + " " + pick(phrase.count, phrase.blockerOne, phrase.blockerMany));
    }
  }
  if (summary.length === 0) {
    return { summary: "Sin actividad", blockers: null };
  }
  return { summary: summary.join(" · "), blockers: joinWithAnd(blockers) };
}
