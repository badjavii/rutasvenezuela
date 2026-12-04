import type { InstitutionPreview } from "../../institution-preview";
import { territoryKey } from "../../territory-preview";
import { TERRITORY_SAMPLE } from "../../v13/sample";
import type { PickerOption } from "@/components/forms/multi-picker";

export const INSTITUTIONS: InstitutionPreview[] = [
  { rif: "DEMO-J-001", name: "Instituto de patrimonio de demostración", level: "estadal", liaison: "Enlace de muestra", decree: "DEMO-01", municipalities: [["Miranda", "Chacao"], ["Miranda", "Baruta"]], blocked: "Tiene funcionarios asociados." },
  { rif: "DEMO-J-002", name: "Centro municipal de cultura de demostración", level: "municipal", liaison: "Enlace de muestra", decree: "DEMO-02", municipalities: [["Distrito Capital", "Libertador"]], blocked: "" },
  { rif: "DEMO-J-003", name: "Red nacional patrimonial de demostración", level: "nacional", liaison: "Enlace de muestra", decree: "DEMO-03", municipalities: [["Lara", "Iribarren"], ["Falcón", "Miranda"]], blocked: "" },
];

export function municipalityOptions(): PickerOption[] {
  const result: PickerOption[] = [];
  for (const record of TERRITORY_SAMPLE) {
    if (record.parts.length === 2) {
      result.push({ value: territoryKey(record.parts), label: record.parts[1], detail: record.parts[0] });
    }
  }
  return result;
}
