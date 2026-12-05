/** @file page.tsx
 * @author Javier Otero
 * @brief Entrada de muestra de Realidad aumentada.
 */
import { Suspense } from "react";
import type { RawSearchParams } from "@/server/lists";
import { CatalogPreview } from "../catalog-preview";
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}) {
  return <Suspense><CatalogPreview view="v15" tab="anclajes" searchParams={searchParams}/></Suspense>;
}
