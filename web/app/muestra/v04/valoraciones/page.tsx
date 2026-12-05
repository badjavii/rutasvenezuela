import type { Metadata } from "next";
import { Suspense } from "react";
import { redirect } from "next/navigation";
import { listHref, pageCount } from "@/components/data-table/list-links";
import { ReviewsPanel } from "@/components/views/route-detail/reviews-panel";
import type { RouteReview } from "@/lib/route-reviews";
import { reviewParams } from "@/server/db/route-reviews";
import { samplePage } from "../../sample-page";
import { BASE_PATH, REVIEWS } from "../sample";
import type { RawSearchParams } from "@/server/lists";
import { RoutePreviewShell, previewVariant } from "../preview-shell";

function searchable(review: RouteReview) {
  return review.autor + " " + review.opinion_textual;
}

function sortValue(review: RouteReview, column: string) {
  const value = review[column as keyof RouteReview];
  if (typeof value === "boolean") return Number(value);
  return value;
}

export const metadata: Metadata = { title: "Valoraciones · Muestra" };

async function ReviewsPreview({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  const raw = await searchParams;
  const variant = previewVariant(raw);
  const params = reviewParams(raw);
  let reviews = REVIEWS;
  if (variant !== "datos") {
    reviews = [];
    params.filters = { [variant]: "1" };
  }
  const { rows, total } = samplePage(reviews, params, searchable, sortValue);
  const path = BASE_PATH + "/valoraciones";
  const lastPage = pageCount(total, params.limit);
  if (params.page > lastPage) redirect(listHref(path, params, { page: lastPage }));
  return (
    <RoutePreviewShell active="valoraciones" variant={variant}>
      <ReviewsPanel items={rows} total={total} params={params} basePath={path} />
    </RoutePreviewShell>
  );
}

export default function ReviewsPreviewPage({ searchParams }: { searchParams: Promise<RawSearchParams> }) {
  return (
    <Suspense>
      <ReviewsPreview searchParams={searchParams} />
    </Suspense>
  );
}
