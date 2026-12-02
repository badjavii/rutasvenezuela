import type { Metadata } from "next";
import { PendingActorsTab } from "./pending-tab";

// Muestra de V18, pestaña Visitantes (HU-09): la implementa Valeria.

export const metadata: Metadata = { title: "Visitantes · Muestra" };

export default function VisitorsPreviewPage() {
  return <PendingActorsTab tab="visitantes" story="HU-09" owner="Valeria" />;
}
