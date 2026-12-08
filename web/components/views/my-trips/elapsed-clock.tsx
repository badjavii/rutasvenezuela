"use client";

import { useEffect, useState } from "react";
import { formatElapsed } from "@/lib/format";

// Reloj del recorrido en curso. El servidor entrega los segundos transcurridos según
// el gestor (ahora menos el inicio), así no importa la zona horaria del navegador; el
// reloj solo suma desde que se muestra.

export function ElapsedClock({ initialSeconds }: { initialSeconds: number }) {
  const [extra, setExtra] = useState(0);

  function startTicking(): () => void {
    const mounted = Date.now();
    function update(): void {
      setExtra(Date.now() - mounted);
    }
    const timer = window.setInterval(update, 1000);
    function stop(): void {
      window.clearInterval(timer);
    }
    return stop;
  }

  useEffect(startTicking, []);

  return (
    <span className="num text-[22px] font-semibold tracking-tight text-ink" role="timer" aria-live="off">
      {formatElapsed(initialSeconds * 1000 + extra)}
    </span>
  );
}
