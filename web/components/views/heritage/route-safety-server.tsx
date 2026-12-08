/**
 * @file route-safety-server.tsx
 * @author Javier Otero
 * @brief Componente de servidor VA-4 para el detalle de ruta de Sebastián.
 */
import {requireViewSession} from "@/server/authenticated-view";
import {loadRouteSafety} from "@/server/heritage-read";
import type {RouteKey} from "@/lib/route-links";
import {SafetyPanel} from "./safety-panel";

/** @brief Obtiene datos reales del gestor y reutiliza el panel de seguridad. */
export async function RouteSafetyServer({route}:{route:RouteKey}) {
  const session=await requireViewSession(["rol_visitante"]);
  const result=await loadRouteSafety(session,route);
  return <SafetyPanel result={result}/>;
}
