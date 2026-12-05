/**
 * @file sign-in-view.tsx
 * @author Sebastián Armas
 * @brief V01 · Iniciar sesión: panel de presentación y formulario.
 */
import type { ReactNode } from "react";

function RouteArt() {
  return (
    <svg className="absolute inset-0 h-full w-full" viewBox="0 0 600 700" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <g fill="none" stroke="#2A5A4C" strokeWidth="1.2">
        <path d="M-20 520 C 120 470, 180 560, 300 500 S 520 380, 640 420" />
        <path d="M-20 560 C 120 510, 200 600, 320 540 S 520 430, 640 470" />
        <path d="M-20 600 C 140 550, 220 640, 340 580 S 540 470, 640 510" />
        <path d="M-20 480 C 100 430, 170 520, 290 460 S 500 330, 640 370" />
        <path d="M-20 440 C 90 390, 160 480, 280 420 S 480 290, 640 320" />
      </g>
      <path d="M70 610 C 160 560, 200 480, 260 470 S 360 380, 430 330 S 520 250, 560 230" fill="none" stroke="#7FB3A0" strokeWidth="2.4" strokeDasharray="2 9" strokeLinecap="round" />
      <circle cx="70" cy="610" r="7" fill="#E6EFEA" />
      <circle cx="260" cy="470" r="5" fill="#BFD6CC" />
      <circle cx="430" cy="330" r="5" fill="#BFD6CC" />
      <circle cx="560" cy="230" r="7" fill="#E6EFEA" />
    </svg>
  );
}

export function SignInView({ children }: { children: ReactNode }) {
  return (
    <main className="grid min-h-screen flex-1 md:grid-cols-2">
      <section className="relative flex flex-col gap-[72px] overflow-hidden bg-[#173F34] p-8 text-white md:p-11">
        <RouteArt />
        <span className="relative text-[15px] font-semibold tracking-tight">RutasVenezuela</span>
        <div className="relative">
          <h2 className="max-w-[15ch] text-[34px] font-semibold leading-[1.08] tracking-[-0.03em]">Rutas turísticas y culturales de Venezuela</h2>
          <p className="mt-3.5 max-w-[42ch] text-[14.5px] text-[#BFD6CC]">
            Visitantes, guías, comercios, instituciones, funcionarios y administradores entran con el mismo formulario. Lo que ves después depende de tu rol.
          </p>
        </div>
      </section>
      <section className="flex items-center justify-center bg-surface p-6 md:p-12">{children}</section>
    </main>
  );
}
