/**
 * @file app-shell.tsx
 * @brief Marco común de las vistas con navegación de actor y datos visibles de usuario.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */
import Link from "next/link";
import type { ReactNode } from "react";
import { Icon, Logo } from "@/components/ui/icon";
import type { ActorRole } from "@/server/db/session";
import { SideNavLinks, TopNavLinks } from "./nav-links";
import { SignOutButton } from "./sign-out-button";
import { navigationFor } from "./navigation";
import type { NavGroup, Navigation } from "./navigation";

// Marco de todas las vistas con sesión. Recibe el rol y los datos visibles de la
// cuenta; quien lo use los obtiene de la sesión. Incluye el cierre de sesión.

export interface ShellUser {
  name: string;
  detail?: string;
}

function initials(name: string): string {
  const words = name.trim().split(/\s+/);
  let result = "";
  for (const word of words.slice(0, 2)) {
    result += word.charAt(0).toUpperCase();
  }
  return result;
}

function UserBadge({ user, roleLabel }: { user: ShellUser; roleLabel: string }) {
  return (
    <div className="flex items-center gap-2.5 text-[13px]">
      <span className="rounded-full border border-accent-line bg-accent-soft px-2.5 py-0.5 text-xs font-medium text-accent-2">{roleLabel}</span>
      <span className="hidden leading-tight sm:block">
        {user.name}
        {user.detail && <small className="block text-[11.5px] text-muted">{user.detail}</small>}
      </span>
      <span aria-hidden="true" className="grid h-8 w-8 place-items-center rounded-full bg-track text-xs font-semibold text-ink-2">
        {initials(user.name)}
      </span>
      <SignOutButton />
    </div>
  );
}

function SideUser({ user, roleLabel }: { user: ShellUser; roleLabel: string }) {
  return (
    <div className="flex items-center gap-2.5 text-[13px]">
      <span aria-hidden="true" className="grid h-8 w-8 shrink-0 place-items-center rounded-full bg-track text-xs font-semibold text-ink-2">
        {initials(user.name)}
      </span>
      <span className="min-w-0 leading-tight">
        <span className="block truncate">{user.name}</span>
        <small className="block truncate text-[11.5px] text-muted">
          {roleLabel}
          {user.detail && " · " + user.detail}
        </small>
        <SignOutButton />
      </span>
    </div>
  );
}

function TopShell({ navigation, user, children }: { navigation: Navigation; user: ShellUser; children: ReactNode }) {
  return (
    <div className="flex min-h-full flex-1 flex-col">
      <header className="sticky top-0 z-10 border-b border-line bg-surface">
        <div className="mx-auto flex max-w-6xl flex-wrap items-center gap-x-6 gap-y-2 px-4 py-3 sm:px-6">
          <Link href="/" aria-label="Inicio">
            <Logo />
          </Link>
          <TopNavLinks links={navigation.groups[0].links} />
          <div className="ml-auto flex items-center gap-4">
            {navigation.action && (
              <Link href={navigation.action.href} className="inline-flex items-center gap-1.5 text-[13.5px] font-medium text-ink-2 hover:text-ink">
                <Icon name="flag" size={16} />
                {navigation.action.label}
              </Link>
            )}
            <UserBadge user={user} roleLabel={navigation.roleLabel} />
          </div>
        </div>
      </header>
      <main className="mx-auto w-full max-w-6xl flex-1 px-4 py-8 sm:px-6">{children}</main>
    </div>
  );
}

function SideShell({ navigation, user, children }: { navigation: Navigation; user: ShellUser; children: ReactNode }) {
  function renderGroup(group: NavGroup) {
    return (
      <div key={group.title} className="mt-3">
        <h6 className="mx-2.5 mb-1.5 text-[11px] font-semibold uppercase tracking-wider text-faint">{group.title}</h6>
        <SideNavLinks links={group.links} />
      </div>
    );
  }

  return (
    <div className="flex min-h-full flex-1 flex-col md:flex-row">
      <aside className="flex flex-col border-b border-line bg-surface px-3 py-4 md:sticky md:top-0 md:h-screen md:w-60 md:border-b-0 md:border-r">
        <Link href="/" aria-label="Inicio" className="px-2 pb-3">
          <Logo />
        </Link>
        {navigation.groups.map(renderGroup)}
        <div className="mt-3 px-2 md:hidden">
          <SignOutButton />
        </div>
        <div className="mt-auto hidden border-t border-line px-2 pt-3 md:block">
          <SideUser user={user} roleLabel={navigation.roleLabel} />
        </div>
      </aside>
      <main className="min-w-0 flex-1 px-4 py-8 sm:px-8">{children}</main>
    </div>
  );
}

/**
 * Renderiza la navegación apropiada al rol de la sesión recibida; no autentica por sí mismo.
 */
export function AppShell({ role, user, children }: { role: ActorRole; user: ShellUser; children: ReactNode }) {
  const navigation = navigationFor(role);
  if (navigation.shell === "sidebar") {
    return (
      <SideShell navigation={navigation} user={user}>
        {children}
      </SideShell>
    );
  }
  return (
    <TopShell navigation={navigation} user={user}>
      {children}
    </TopShell>
  );
}
