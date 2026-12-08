/**
 * @file sign-in.ts
 * @author Sebastián Armas
 * @brief Tipos de identificador de V01 y estado del formulario de inicio de sesión.
 * @note El tipo dice en qué relación buscar el identificador; no concede privilegios:
 * el rol lo deriva el gestor de la cuenta encontrada (HU-08, RR-61).
 */

export interface IdentifierType {
  value: "visitante" | "guia" | "comercio" | "ente" | "funcionario" | "administrador";
  label: string;
  actor: string;
}

export const IDENTIFIER_TYPES: readonly IdentifierType[] = [
  { value: "visitante", label: "Cédula o pasaporte", actor: "Visitante" },
  { value: "guia", label: "Registro Turístico Nacional", actor: "Guía" },
  { value: "comercio", label: "RIF jurídico", actor: "Comercio" },
  { value: "ente", label: "RIF institucional", actor: "Institución" },
  { value: "funcionario", label: "Cédula", actor: "Funcionario" },
  { value: "administrador", label: "Cédula", actor: "Administrador" },
];

export interface SignInState {
  error: string | null;
  type: string;
  identifier: string;
}

export const INITIAL_SIGN_IN: SignInState = { error: null, type: "visitante", identifier: "" };

/** @brief Busca el tipo de identificador por su valor; null si no es de la lista. */
export function identifierType(value: string): IdentifierType | null {
  for (const type of IDENTIFIER_TYPES) {
    if (type.value === value) {
      return type;
    }
  }
  return null;
}
