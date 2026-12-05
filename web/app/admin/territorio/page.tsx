/** @brief V13: entrada de catálogo territorial. */
import {Suspense} from "react";
import type {RawSearchParams} from "@/server/lists";
import {TerritoryPage} from "./territory-page";
export default function Page({searchParams}:{searchParams:Promise<RawSearchParams>}) {return <Suspense><TerritoryPage parent={[]} searchParams={searchParams}/></Suspense>;}
