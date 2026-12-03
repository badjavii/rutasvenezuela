import { decodeKeyParts, encodeKeyParts } from "@/lib/key-parts";

// Solo fixtures de presentación. El gestor es quien valida los registros reales.
export interface TerritoryRecord {
  parts: string[];
  blocked: string;
}

export function territoryKey(parts: string[]): string {
  return encodeKeyParts(parts);
}

export function territoryRows(records: TerritoryRecord[], parent: string[]): TerritoryRecord[] {
  function belongs(row: TerritoryRecord): boolean {
    if (row.parts.length !== parent.length + 1) {
      return false;
    }
    for (let index = 0; index < parent.length; index += 1) {
      if (row.parts[index] !== parent[index]) {
        return false;
      }
    }
    return true;
  }
  return records.filter(belongs);
}

export function findTerritory(records: TerritoryRecord[], key: string, length: number): TerritoryRecord | null {
  if (![1, 2, 3].includes(length)) {
    return null;
  }
  const lengths = Array<number>(length).fill(100);
  const parts = decodeKeyParts(key, lengths);
  if (parts === null) {
    return null;
  }
  for (const row of records) {
    if (territoryKey(row.parts) === territoryKey(parts)) {
      return row;
    }
  }
  return null;
}

export function territoryConflict(records: TerritoryRecord[], parts: string[], previous: string[] | null): boolean {
  if (previous !== null && territoryKey(previous) === territoryKey(parts)) {
    return false;
  }
  return findTerritory(records, territoryKey(parts), parts.length) !== null;
}
