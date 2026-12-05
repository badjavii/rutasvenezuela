/** @brief Entrada al catálogo realidad-aumentada. */
import {Suspense} from "react";
import type {RawSearchParams} from "@/server/lists";
import {LiveCatalogView} from "@/components/views/heritage/live-catalog-view";
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}) {return <Suspense><LiveCatalogView view="realidad-aumentada" tab="anclajes" searchParams={searchParams}/></Suspense>;}
