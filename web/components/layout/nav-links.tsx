"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { classNames } from "@/lib/class-names";
import { isActiveLink } from "./navigation";
import type { NavLink } from "./navigation";

// Enlaces de navegación con el de la sección actual resaltado. Es el único componente
// de cliente de la barra: necesita la ruta actual.

export function TopNavLinks({ links }: { links: NavLink[] }) {
  const pathname = usePathname();

  function renderLink(link: NavLink) {
    const active = isActiveLink(pathname, link.href);
    let current: "page" | undefined = undefined;
    if (active) {
      current = "page";
    }
    return (
      <Link
        key={link.href}
        href={link.href}
        aria-current={current}
        className={classNames(
          "rounded-[9px] px-3 py-2 text-[13.5px] font-medium transition-colors",
          active && "bg-track text-ink",
          !active && "text-muted hover:text-ink",
        )}
      >
        {link.label}
      </Link>
    );
  }

  return <nav className="flex flex-wrap items-center gap-1">{links.map(renderLink)}</nav>;
}

export function SideNavLinks({ links }: { links: NavLink[] }) {
  const pathname = usePathname();

  function renderLink(link: NavLink) {
    const active = isActiveLink(pathname, link.href);
    let current: "page" | undefined = undefined;
    if (active) {
      current = "page";
    }
    return (
      <Link
        key={link.href}
        href={link.href}
        aria-current={current}
        className={classNames(
          "flex items-center gap-2.5 rounded-lg px-2.5 py-2 text-[13.5px] font-medium transition-colors",
          active && "bg-track text-ink",
          !active && "text-ink-2 hover:bg-side",
        )}
      >
        {link.label}
      </Link>
    );
  }

  return <nav className="flex flex-col gap-0.5">{links.map(renderLink)}</nav>;
}
