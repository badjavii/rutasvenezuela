// Clave de un hito en el modelo (pk_hito): estado, municipio, parroquia y nombre. Viaja
// en los formularios como arreglo JSON, para que ningún carácter del nombre se confunda
// con un separador.

export interface LandmarkKey {
  state: string;
  municipality: string;
  parish: string;
  name: string;
}

// Los cuatro campos son VARCHAR(100) NOT NULL.
const MAX_LENGTH = 100;

export function encodeLandmarkKey(key: LandmarkKey): string {
  return JSON.stringify([key.state, key.municipality, key.parish, key.name]);
}

function isKeyPart(value: unknown): value is string {
  return typeof value === "string" && value.length > 0 && value.length <= MAX_LENGTH;
}

function parseJson(value: string): unknown {
  try {
    return JSON.parse(value);
  } catch {
    return null;
  }
}

export function decodeLandmarkKey(value: string): LandmarkKey | null {
  const parsed = parseJson(value);
  if (!Array.isArray(parsed) || parsed.length !== 4) {
    return null;
  }
  const [state, municipality, parish, name] = parsed;
  if (!isKeyPart(state) || !isKeyPart(municipality) || !isKeyPart(parish) || !isKeyPart(name)) {
    return null;
  }
  return { state: state, municipality: municipality, parish: parish, name: name };
}
