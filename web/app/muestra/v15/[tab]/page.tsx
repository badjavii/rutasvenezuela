/** @brief Pestaña de muestra del catálogo Realidad aumentada. */
import { Suspense } from "react";
import type { RawSearchParams } from "@/server/lists";
import { CatalogPreview } from "../../catalog-preview";
async function Content({params,searchParams}:{params:Promise<{tab:string}>;searchParams:Promise<RawSearchParams>}) {
  const route=await params;
  return <CatalogPreview view="v15" tab={route.tab} searchParams={searchParams}/>;
}
export default function Page(props:{params:Promise<{tab:string}>;searchParams:Promise<RawSearchParams>}) {
  return <Suspense><Content {...props}/></Suspense>;
}
