/**
 * @file page.tsx
 * @author Javier Otero
 * @brief Muestra de VA-4 dentro del detalle de ruta de Sebastián.
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { Callout } from "@/components/ui/callout";
import { SafetyPanel,SafetyBadge } from "@/components/views/heritage/safety-panel";
import type { SafetyResult } from "@/components/views/heritage/safety-panel";
import type { RawSearchParams } from "@/server/lists";
import { RoutePreviewShell,previewVariant } from "../preview-shell";
export const metadata:Metadata={title:"Seguridad · Muestra"};
const NORMAL:SafetyResult={level:"rojo",average:4.1,count:128,incidents:[{id:22,severity:"crítico",narrative:"Interrupción de un tramo de demostración.",detected:"2026-12-04 10:00"}]};
const EMPTY:SafetyResult={level:"verde",average:null,count:0,incidents:[]};

/** @brief Representa datos, ausencia de valoraciones y acceso restringido. */
async function SafetyPreview({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  const raw=await searchParams;
  const variant=previewVariant(raw);
  let result=NORMAL;
  if (variant==="vacio") result=EMPTY;
  if (variant==="privada") {
    return <RoutePreviewShell active="seguridad" variant={variant}><Callout tone="crit">La seguridad de una ruta privada ajena no está disponible.</Callout></RoutePreviewShell>;
  }
  return <RoutePreviewShell active="seguridad" variant={variant} headerExtra={<SafetyBadge result={result}/>}>
    <div className="grid gap-4"><Callout tone="info">Muestra con indicadores ficticios. El criterio sin valoraciones queda pendiente de ratificación.</Callout><SafetyPanel result={result}/></div>
  </RoutePreviewShell>;
}
export default function SafetyPreviewPage({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  return <Suspense><SafetyPreview searchParams={searchParams}/></Suspense>;
}
