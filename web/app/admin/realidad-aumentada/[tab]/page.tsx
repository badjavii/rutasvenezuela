/** @brief Pestaña real del catálogo realidad-aumentada. */
import {Suspense} from "react";
import type {RawSearchParams} from "@/server/lists";
import {LiveCatalogView} from "@/components/views/heritage/live-catalog-view";
async function Content({params,searchParams}:{params:Promise<{tab:string}>;searchParams:Promise<RawSearchParams>}) {
  const {tab}=await params;return <LiveCatalogView view="realidad-aumentada" tab={tab} searchParams={searchParams}/>;
}
export default function Page(props:{params:Promise<{tab:string}>;searchParams:Promise<RawSearchParams>}){return <Suspense><Content {...props}/></Suspense>;}
