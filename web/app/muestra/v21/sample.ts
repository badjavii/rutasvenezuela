import type { RouteFlowRow } from "@/components/views/route-flow/route-flow-report";
import type { TerritoryOption } from "@/lib/territory";

// Datos de ejemplo de V21 (RP-3), solo para /muestra, tomados del prototipo de la
// primera entrega. La vista real los pide al gestor, que limita las rutas a la
// competencia de la institución y aplica el rango de fechas.

export const BASE_PATH = "/muestra/v21";

export const INSTITUTION = "el Instituto de Patrimonio Cultural";

export const COMPETENCE: TerritoryOption[] = [
  { state: "Distrito Capital", municipalities: ["Libertador"] },
  { state: "Miranda", municipalities: ["Baruta", "Brión", "Chacao", "Sucre"] },
];

const DC = "Distrito Capital";

export const ROWS: RouteFlowRow[] = [
  { id: "1", name: "Ruta Fundacional de Caracas", kind: "fija", originState: DC, originMunicipality: "Libertador", started: 1284, completed: 1103, abandoned: 158, rating: 4.6, safety: 4.1, evaluations: 912, topLandmark: { name: "Plaza Bolívar", passes: 1261 } },
  { id: "2", name: "Ruta del Ávila: Sabas Nieves", kind: "fija", originState: "Miranda", originMunicipality: "Chacao", started: 1106, completed: 812, abandoned: 279, rating: 4.2, safety: 3.6, evaluations: 640, topLandmark: { name: "Puesto de guardaparques Sabas Nieves", passes: 1098 } },
  { id: "3", name: "Paseo Los Próceres", kind: "fija", originState: DC, originMunicipality: "Libertador", started: 873, completed: 790, abandoned: 71, rating: 4.7, safety: 4.5, evaluations: 588, topLandmark: { name: "Monumento a los Próceres", passes: 866 } },
  { id: "4", name: "Ruta del Cacao", kind: "fija", originState: "Miranda", originMunicipality: "Brión", started: 642, completed: 498, abandoned: 131, rating: 4.4, safety: 3.8, evaluations: 377, topLandmark: { name: "Iglesia de San José de Curiepe", passes: 611 } },
  { id: "5", name: "Petare colonial", kind: "fija", originState: "Miranda", originMunicipality: "Sucre", started: 398, completed: 251, abandoned: 140, rating: 3.7, safety: 2.9, evaluations: 196, topLandmark: { name: "Plaza Sucre de Petare", passes: 384 } },
  { id: "6", name: "Caracas de los techos rojos", kind: "dinámica pública", originState: DC, originMunicipality: "Libertador", started: 214, completed: 171, abandoned: 39, rating: null, safety: null, evaluations: 0, topLandmark: { name: "Casa Natal del Libertador", passes: 203 } },
];
