/** @file page.tsx
 * @author Javier Otero
 * @brief Entrada de muestra de Hitos y eventos.
 */
import { Suspense } from "react";
import type { RawSearchParams } from "@/server/lists";
import { CatalogPreview } from "../catalog-preview";
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  return <Suspense><CatalogPreview view="v14" tab="hitos" searchParams={searchParams}/></Suspense>;
}
