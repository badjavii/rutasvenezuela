/**
 * @file page.tsx
 * @author Javier Otero
 * @brief V06/HU-22: consulta y publicación reales, con sesión verificada.
 */
import {Suspense} from "react";
import {AppShell} from "@/components/layout/app-shell";
import {MyTripsHeader} from "@/components/views/my-trips/my-trips-header";
import {ReviewView} from "@/components/views/my-trips/review-view";
import {requireViewSession} from "@/server/authenticated-view";
import {loadReviewTrips} from "@/server/review-publication";
import {publishReviewAction} from "@/server/actions/reviews";

async function Content() {
  const session=await requireViewSession(["rol_visitante"]);
  const trips=await loadReviewTrips(session);
  let initialId=0;
  let active=0;
  for(const trip of trips) {
    if(trip.status===null) active++;
    if(initialId===0 && trip.route.eligible) initialId=trip.id;
  }
  if(initialId===0 && trips.length>0) initialId=trips[0].id;
  return <AppShell role={session.role} user={{name:"Cuenta "+session.accountId}}>
    <MyTripsHeader basePath="/mis-recorridos" active="evaluar" counts={{active:active,history:trips.length}}/>
    <div className="mt-5"><ReviewView trips={trips} initialId={initialId} initialKind="ruta" action={publishReviewAction}/></div>
  </AppShell>;
}
export default function Page(){return <Suspense><Content/></Suspense>;}
