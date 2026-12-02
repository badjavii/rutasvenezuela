import type { Metadata } from "next";
import { AppShell } from "@/components/layout/app-shell";
import { MyTripsHeader } from "@/components/views/my-trips/my-trips-header";
import { PendingPanel } from "../../pending-panel";
import { BASE_PATH, HISTORY } from "../sample";

// Muestra de V06, pestaña Evaluar (HU-22): la implementa Javier. Aquí solo reserva su
// lugar entre las pestañas de Mis recorridos.

export const metadata: Metadata = { title: "Evaluar · Muestra" };

export default function EvaluatePreviewPage() {
  return (
    <AppShell role="rol_visitante" user={{ name: "Visitante de muestra", detail: "sin sesión" }}>
      <MyTripsHeader basePath={BASE_PATH} active="evaluar" counts={{ active: 1, history: HISTORY.length }} />
      <div className="mt-5">
        <PendingPanel story="HU-22" owner="Javier" />
      </div>
    </AppShell>
  );
}
