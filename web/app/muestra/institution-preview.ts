export interface InstitutionPreview {
  rif: string;
  name: string;
  level: string;
  liaison: string;
  decree: string;
  municipalities: string[][];
  blocked: string;
}

// Respuestas simuladas para los estados de HU-31; no son autorización real.
export function institutionConflict(rows: InstitutionPreview[], rif: string, name: string, previous: string): string {
  for (const row of rows) {
    if (row.rif !== previous && row.rif === rif) {
      return "rif";
    }
    if (row.rif !== previous && row.name === name) {
      return "denominacion";
    }
  }
  return "";
}

export function competencyError(level: string, municipalities: string[][]): string {
  if (municipalities.length === 0) {
    return "Asigna al menos un municipio (RR-16).";
  }
  if (level === "municipal" && municipalities.length !== 1) {
    return "Un ente municipal tiene competencia sobre un solo municipio (RR-82).";
  }
  if (level === "estadal") {
    for (const item of municipalities) {
      if (item[0] !== municipalities[0][0]) {
        return "Los municipios de un ente estadal deben pertenecer al mismo estado (RR-82).";
      }
    }
  }
  return "";
}
