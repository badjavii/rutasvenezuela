/**
 * @file visitors.ts
 * @author Valeria Loreto
 * @brief Campos del perfil compartidos por el formulario y las operaciones de visitantes.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
export const visitorFields = [
  ["cedula_pasaporte", "Cédula o pasaporte", 30],
  ["nombres", "Nombres", 100],
  ["apellidos", "Apellidos", 100],
  ["pais_origen", "País de origen", 100],
  ["idioma_nativo", "Idioma nativo", 100],
  ["telefono_emergencia", "Teléfono de emergencia", 30],
  ["grupo_sanguineo", "Grupo sanguíneo", 30],
  ["accesibilidad", "Accesibilidad", 100],
] as const;

export type VisitorField = typeof visitorFields[number][0];
export type Visitor = Record<VisitorField, string> & { id_cuenta: number };
