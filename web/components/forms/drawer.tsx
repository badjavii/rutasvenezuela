"use client";
/**
 * @file drawer.tsx
 * @brief Panel lateral de registro y edición, sincronizado con la URL.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */

import { useEffect, useRef } from "react";
import type { ReactNode } from "react";
import { useRouter } from "next/navigation";
import { Icon } from "@/components/ui/icon";

// Panel lateral para registrar o editar desde una tabla (V16, V18). Se abre cuando la
// URL lo pide y, al cerrarlo (botón o Escape), vuelve a la URL de la tabla.

export interface DrawerProps {
  title: string;
  description?: string;
  closeHref: string;
  children: ReactNode;
}

/**
 * Abre el diálogo al montarse y devuelve al usuario a la URL del listado al cerrarse.
 */
export function Drawer({ title, description, closeHref, children }: DrawerProps) {
  const dialog = useRef<HTMLDialogElement>(null);
  const router = useRouter();

  function openOnMount(): void {
    if (dialog.current !== null && !dialog.current.open) {
      dialog.current.showModal();
    }
  }
  useEffect(openOnMount, []);

  function handleClose(): void {
    router.push(closeHref, { scroll: false });
  }

  return (
    <dialog
      ref={dialog}
      onClose={handleClose}
      aria-label={title}
      className="m-0 ml-auto h-dvh max-h-none w-[min(560px,100vw)] max-w-none border-l border-line bg-surface p-0 text-ink backdrop:bg-ink/25"
    >
      <div className="flex h-full flex-col">
        <div className="flex items-start justify-between gap-4 border-b border-line px-6 py-5">
          <div>
            <h3 className="text-lg font-semibold tracking-tight">{title}</h3>
            {description && <p className="mt-0.5 text-[13px] text-muted">{description}</p>}
          </div>
          <form method="dialog">
            <button type="submit" aria-label="Cerrar" className="grid h-8 w-8 place-items-center rounded-lg text-muted hover:bg-side">
              <Icon name="x" size={16} />
            </button>
          </form>
        </div>
        <div className="min-h-0 flex-1 overflow-y-auto">{children}</div>
      </div>
    </dialog>
  );
}
