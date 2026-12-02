import Link from "next/link";
import { Logo } from "@/components/ui/icon";
import { buttonClass } from "@/components/ui/button";

export default function NotFound() {
  return (
    <main className="flex flex-1 flex-col items-center justify-center gap-4 p-8 text-center">
      <Logo />
      <h1 className="text-2xl font-semibold tracking-tight">Esta página no existe</h1>
      <p className="max-w-md text-muted">La dirección no corresponde a ninguna vista, o lo que buscabas ya no está registrado.</p>
      <Link href="/" className={buttonClass("ghost")}>
        Volver al inicio
      </Link>
    </main>
  );
}
