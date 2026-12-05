/**
 * @file navigation.ts
 * @brief Define los enlaces y la disposición de navegación de cada actor.
 * @note La presentación consume resultados o acciones; no concede privilegios.
 */
import type { ActorRole } from "@/server/db/session";

// Navegación de cada rol, tomada de las vistas de la primera entrega: barra superior
// para visitante, guía, comercio, funcionario e institución (V02–V12, V19–V21) y barra
// lateral para el administrador (V13–V18). Mostrar un enlace no da permiso: el gestor
// decide qué puede hacer cada rol.

export interface NavLink {
  label: string;
  href: string;
}

export interface NavGroup {
  title: string;
  links: NavLink[];
}

export interface Navigation {
  shell: "top" | "sidebar";
  roleLabel: string;
  groups: NavGroup[];
  action: NavLink | null;
}

const REPORT_INCIDENT: NavLink = { label: "Reportar incidencia", href: "/incidencias/nueva" };

const PARTNER_LINKS: NavLink[] = [
  { label: "Credenciales", href: "/credenciales/validar" },
  { label: "Mis experiencias", href: "/mis-experiencias" },
  { label: "Desempeño", href: "/desempeno" },
];

const ROUTE_FLOW_REPORT: NavLink = { label: "Afluencia por ruta", href: "/reportes/afluencia-por-ruta" };

/**
 * Obtiene el conjunto de enlaces y el tipo de navegación de un rol.
 */
export function navigationFor(role: ActorRole): Navigation {
  switch (role) {
    case "rol_visitante":
      return {
        shell: "top",
        roleLabel: "Visitante",
        groups: [
          {
            title: "",
            links: [
              { label: "Explorar", href: "/explorar" },
              { label: "Mis rutas", href: "/mis-rutas" },
              { label: "Mis recorridos", href: "/mis-recorridos" },
              { label: "Mis credenciales", href: "/mis-credenciales" },
            ],
          },
        ],
        action: REPORT_INCIDENT,
      };
    case "rol_guia":
      return { shell: "top", roleLabel: "Guía", groups: [{ title: "", links: PARTNER_LINKS }], action: REPORT_INCIDENT };
    case "rol_comercio":
      return { shell: "top", roleLabel: "Comercio", groups: [{ title: "", links: PARTNER_LINKS }], action: null };
    case "rol_funcionario":
      return {
        shell: "top",
        roleLabel: "Funcionario",
        groups: [{ title: "", links: [{ label: "Incidencias", href: "/incidencias" }, { label: "Reportes", href: ROUTE_FLOW_REPORT.href }] }],
        action: REPORT_INCIDENT,
      };
    case "rol_ente":
      return {
        shell: "top",
        roleLabel: "Institución",
        groups: [
          {
            title: "",
            links: [{ label: "Conservación e incidencias", href: "/reportes/conservacion-e-incidencias" }, ROUTE_FLOW_REPORT],
          },
        ],
        action: null,
      };
    case "rol_administrador":
      return {
        shell: "sidebar",
        roleLabel: "Administrador",
        groups: [
          {
            title: "Catálogo",
            links: [
              { label: "Territorio", href: "/admin/territorio" },
              { label: "Hitos y eventos", href: "/admin/hitos" },
              { label: "Realidad aumentada", href: "/admin/realidad-aumentada" },
              { label: "Vías y paradas", href: "/admin/vias" },
              { label: "Rutas", href: "/admin/rutas" },
            ],
          },
          { title: "Personas", links: [{ label: "Actores", href: "/admin/actores" }] },
        ],
        action: null,
      };
  }
}

export function isActiveLink(pathname: string, href: string): boolean {
  return pathname === href || pathname.startsWith(href + "/");
}
