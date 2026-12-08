import type { Metadata } from "next";
import { PendingActorsTab } from "../pending-tab";

// Muestra de V18, pestaña Funcionarios (HU-26): la implementa Valeria.

export const metadata: Metadata = { title: "Funcionarios · Muestra" };

export default function OfficialsPreviewPage() {
  return <PendingActorsTab tab="funcionarios" story="HU-26" owner="Valeria" />;
}
