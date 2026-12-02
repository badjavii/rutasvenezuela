import type { PickerOption } from "@/components/forms/multi-picker";
import type { GuideRow } from "@/components/views/actors/actors-views";
import type { GuideDraft } from "@/components/views/actors/guide-form";
import { encodeKeyParts } from "@/lib/key-parts";
import type { ListConfig } from "@/server/lists";

// Datos de ejemplo de V18, solo para /muestra. La vista real pide la lista al gestor,
// que filtra, ordena y pagina, y cuenta la actividad de cada guía.

export const BASE_PATH = "/muestra/v18";

export const COUNTS = { guias: 4 };

export const GUIDE_LIST: ListConfig = { sortable: ["rtn", "licencia", "tarifa"], defaultSort: "rtn", pageSize: 5 };

function municipality(state: string, name: string): PickerOption {
  return { value: encodeKeyParts([state, name]), label: name, detail: state };
}

export const MUNICIPALITIES: PickerOption[] = [
  municipality("Distrito Capital", "Libertador"),
  municipality("Miranda", "Baruta"),
  municipality("Miranda", "Brión"),
  municipality("Miranda", "Chacao"),
  municipality("Miranda", "Sucre"),
];

export const GUIDES: GuideRow[] = [
  {
    key: { rtn: "0187-2214", license: "LIC-DC-5530" },
    accreditation: "INATUR, guía de patrimonio",
    years: 12,
    specialties: ["Historia colonial", "Independencia"],
    languages: ["Español", "Inglés"],
    hourlyRate: 320,
    zone: ["Libertador"],
    activity: { routes: 3, experiences: 2, hires: 9, validations: 41 },
  },
  {
    key: { rtn: "0233-9051", license: "LIC-DC-6102" },
    accreditation: "INATUR, guía de patrimonio",
    years: 8,
    specialties: ["Arquitectura"],
    languages: ["Español", "Italiano"],
    hourlyRate: 280,
    zone: ["Libertador", "Chacao"],
    activity: { routes: 2, experiences: 3, hires: 0, validations: 17 },
  },
  {
    key: { rtn: "0302-1188", license: "LIC-MI-0471" },
    accreditation: "Baquiano comunitario, consejo comunal de Curiepe",
    years: 20,
    specialties: ["Ecoturismo"],
    languages: ["Español"],
    hourlyRate: 250,
    zone: ["Brión"],
    activity: { routes: 0, experiences: 1, hires: 0, validations: 0 },
  },
  {
    key: { rtn: "0145-7720", license: "LIC-MI-0933" },
    accreditation: "INATUR, guía cultural",
    years: 5,
    specialties: ["Cultura afrovenezolana"],
    languages: ["Español", "Inglés"],
    hourlyRate: 300,
    zone: ["Sucre", "Baruta"],
    activity: { routes: 0, experiences: 0, hires: 0, validations: 0 },
  },
];

function zoneOptions(names: string[]): PickerOption[] {
  const result: PickerOption[] = [];
  for (const name of names) {
    for (const option of MUNICIPALITIES) {
      if (option.label === name) {
        result.push(option);
      }
    }
  }
  return result;
}

export function guideDraft(row: GuideRow): GuideDraft {
  return {
    key: row.key,
    accreditation: row.accreditation,
    years: row.years,
    specialties: row.specialties,
    languages: row.languages,
    hourlyRate: row.hourlyRate.toFixed(2).replace(".", ","),
    zone: zoneOptions(row.zone),
  };
}
