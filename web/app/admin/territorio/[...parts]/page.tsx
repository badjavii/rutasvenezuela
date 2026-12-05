/** @brief V13: municipios y parroquias por clave territorial. */
import {Suspense} from "react";
import type {RawSearchParams} from "@/server/lists";
import {TerritoryPage} from "../territory-page";
async function Content(props:{params:Promise<{parts:string[]}>;searchParams:Promise<RawSearchParams>}) {
  const {parts}=await props.params;return <TerritoryPage parent={parts} searchParams={props.searchParams}/>;
}
export default function Page(props:{params:Promise<{parts:string[]}>;searchParams:Promise<RawSearchParams>}) {return <Suspense><Content {...props}/></Suspense>;}
