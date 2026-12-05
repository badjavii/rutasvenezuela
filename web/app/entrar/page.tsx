/**
 * @file page.tsx
 * @author Sebastián Armas
 * @brief V01 · Iniciar sesión (HU-08).
 */
import type { Metadata } from "next";
import { Suspense } from "react";
import { redirect } from "next/navigation";
import { navigationFor } from "@/components/layout/navigation";
import { SignInForm } from "@/components/views/sign-in/sign-in-form";
import { SignInView } from "@/components/views/sign-in/sign-in-view";
import { signIn } from "@/server/actions/auth";
import { getVerifiedSession } from "@/server/db/verified-session";

export const metadata: Metadata = { title: "Iniciar sesión · RutasVenezuela" };

// Con una sesión vigente no se vuelve a pedir: se va al inicio del rol.
async function Content() {
  const session = await getVerifiedSession();
  if (session !== null) {
    redirect(navigationFor(session.role).groups[0].links[0].href);
  }
  return <SignInForm action={signIn} />;
}

export default function SignInPage() {
  return (
    <SignInView>
      <Suspense>
        <Content />
      </Suspense>
    </SignInView>
  );
}
