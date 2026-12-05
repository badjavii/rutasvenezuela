import type { TerritoryRecord } from "../territory-preview";

// Subconjunto de los datos de demostración del PR #41. No consulta PostgreSQL.
const DATA: [string, string, string[]][] = [
  ["Distrito Capital", "Libertador", ["Catedral", "El Recreo", "San José"]],
  ["Miranda", "Chacao", ["Chacao"]],
  ["Miranda", "Baruta", ["El Cafetal", "Las Minas de Baruta"]],
  ["Miranda", "Sucre", ["Petare", "Leoncio Martínez"]],
  ["Miranda", "Brión", ["Higuerote", "Curiepe"]],
  ["Mérida", "Libertador", ["Milla", "Sagrario"]],
  ["Zulia", "Maracaibo", ["Bolívar", "Santa Lucía"]],
  ["Carabobo", "Valencia", ["Catedral", "San Blas"]],
  ["Lara", "Iribarren", ["Catedral", "Unión"]],
  ["Falcón", "Miranda", ["Santa Ana", "San Antonio"]],
];

function buildRecords(): TerritoryRecord[] {
  const rows: TerritoryRecord[] = [];
  const states = new Set<string>();
  for (const [state, municipality, parishes] of DATA) {
    if (!states.has(state)) {
      states.add(state);
      rows.push({ parts: [state], blocked: "Tiene municipios asociados." });
    }
    rows.push({ parts: [state, municipality], blocked: "Tiene parroquias asociadas." });
    for (const parish of parishes) {
      let blocked = "";
      if (parish === parishes[0]) {
        blocked = "Tiene hitos asociados.";
      }
      rows.push({ parts: [state, municipality, parish], blocked: blocked });
    }
  }
  rows.push({ parts: ["Amazonas"], blocked: "" });
  return rows;
}

export const TERRITORY_SAMPLE = buildRecords();
