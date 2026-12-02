import type { Metadata } from "next";
import { PendingActorsTab } from "../pending-tab";

// Muestra de V18, pestaña Comercios (HU-30): la implementa Valeria.

export const metadata: Metadata = { title: "Comercios · Muestra" };

export default function BusinessesPreviewPage() {
  return <PendingActorsTab tab="comercios" story="HU-30" owner="Valeria" />;
}
