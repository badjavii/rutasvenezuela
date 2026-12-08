import type { Metadata } from "next";
import { GeistMono } from "geist/font/mono";
import { GeistSans } from "geist/font/sans";
import "./globals.css";

export const metadata: Metadata = {
  title: "RutasVenezuela",
  description: "Rutas turísticas, patrimonio y movilidad de Venezuela",
};

// Geist viene en el paquete geist (next/font/local): no se descarga al compilar ni al
// abrir la página, así funciona sin conexión el día de la defensa.
export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="es" className={GeistSans.variable + " " + GeistMono.variable + " h-full antialiased"}>
      <body className="flex min-h-full flex-col">{children}</body>
    </html>
  );
}
