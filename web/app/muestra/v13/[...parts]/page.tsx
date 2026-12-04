import { Suspense } from "react";
import type { RawSearchParams } from "@/server/lists";
import { TerritoryPreview } from "../preview";
async function TerritoryChild({ params, searchParams }: { params: Promise<{ parts: string[] }>; searchParams: Promise<RawSearchParams> }) {
  const route = await params;
  return <TerritoryPreview parent={route.parts} searchParams={searchParams} />;
}
export default function TerritoryChildPage(props: { params: Promise<{ parts: string[] }>; searchParams: Promise<RawSearchParams> }) {
  return <Suspense><TerritoryChild {...props} /></Suspense>;
}
