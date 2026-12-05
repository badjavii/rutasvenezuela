import type { Metadata } from "next";
import { Suspense } from "react";
import type { RawSearchParams } from "@/server/lists";
import { TerritoryPreview } from "./preview";
export const metadata: Metadata = { title: "Territorio · Muestra" };
export default function TerritoryPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return <Suspense><TerritoryPreview parent={[]} searchParams={searchParams} /></Suspense>;
}
