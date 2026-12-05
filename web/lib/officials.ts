/**
 * @file officials.ts
 * @author Valeria Loreto
 * @brief Datos de ficha y campos de entrada de los funcionarios en V18.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
export const officialsPath = "/admin/actores/funcionarios";
export const officialFields = [
  ["cedula_funcionario", "Cédula", 30],
  ["nombre_funcionario", "Nombre", 100],
  ["cargo", "Cargo", 100],
  ["rif_institucional", "Institución", 30],
] as const;
export type InstitutionOption = { rif_institucional: string; denominacion: string };
export type Official = Record<typeof officialFields[number][0], string> & InstitutionOption & { id_cuenta: number };
