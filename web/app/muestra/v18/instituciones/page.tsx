import type { Metadata } from "next";
import { PendingActorsTab } from "../pending-tab";

// Muestra de V18, pestaña Instituciones (HU-31): la implementa Javier.

export const metadata: Metadata = { title: "Instituciones · Muestra" };

export default function InstitutionsPreviewPage() {
  return <PendingActorsTab tab="instituciones" story="HU-31" owner="Javier" />;
}
