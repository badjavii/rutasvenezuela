import { AppShell } from "@/components/layout/app-shell";
import { ActorsHeader } from "@/components/views/actors/actors-views";
import type { ActorsTab } from "@/components/views/actors/actors-views";
import { PendingPanel } from "../pending-panel";
import { BASE_PATH, COUNTS } from "./sample";

// Pestañas de V18 que implementan otros integrantes: la muestra solo reserva su lugar.
export function PendingActorsTab({ tab, story, owner }: { tab: ActorsTab; story: string; owner: string }) {
  return (
    <AppShell role="rol_administrador" user={{ name: "Administrador de muestra", detail: "sin sesión" }}>
      <ActorsHeader basePath={BASE_PATH} active={tab} counts={COUNTS} />
      <div className="mt-5">
        <PendingPanel story={story} owner={owner} />
      </div>
    </AppShell>
  );
}
