/** @brief Entrada al catálogo hitos. */
import {Suspense} from "react";
import type {RawSearchParams} from "@/server/lists";
import {LiveCatalogView} from "@/components/views/heritage/live-catalog-view";
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}) {return <Suspense><LiveCatalogView view="hitos" tab="hitos" searchParams={searchParams}/></Suspense>;}
