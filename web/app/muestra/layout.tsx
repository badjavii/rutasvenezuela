import { notFound } from "next/navigation";
import type { ReactNode } from "react";

// Todo lo que cuelga de /muestra es solo de desarrollo: datos de ejemplo para revisar
// las vistas mientras no existen las rutinas. En producción no existe.
export default function ShowcaseLayout({ children }: { children: ReactNode }) {
  if (process.env.NODE_ENV === "production") {
    notFound();
  }
  return children;
}
