import { describe, expect, it } from "vitest";
import { isActiveLink, navigationFor } from "./navigation";
import type { NavLink } from "./navigation";

function hrefs(links: NavLink[]): string[] {
  const result: string[] = [];
  for (const link of links) {
    result.push(link.href);
  }
  return result;
}

function visitor(): void {
  const navigation = navigationFor("rol_visitante");
  expect(navigation.shell).toBe("top");
  expect(navigation.roleLabel).toBe("Visitante");
  expect(hrefs(navigation.groups[0].links)).toEqual(["/explorar", "/mis-rutas", "/mis-recorridos", "/mis-credenciales"]);
  expect(navigation.action).toEqual({ label: "Reportar incidencia", href: "/incidencias/nueva" });
}

function admin(): void {
  const navigation = navigationFor("rol_administrador");
  expect(navigation.shell).toBe("sidebar");
  expect(navigation.groups[0].title).toBe("Catálogo");
  expect(hrefs(navigation.groups[0].links)).toEqual([
    "/admin/territorio",
    "/admin/hitos",
    "/admin/realidad-aumentada",
    "/admin/vias",
    "/admin/rutas",
  ]);
  expect(navigation.groups[1].title).toBe("Personas");
  expect(hrefs(navigation.groups[1].links)).toEqual(["/admin/actores"]);
  expect(navigation.action).toBeNull();
}

function partners(): void {
  const commerce = navigationFor("rol_comercio");
  const guide = navigationFor("rol_guia");
  expect(hrefs(commerce.groups[0].links)).toEqual(["/credenciales/validar", "/mis-experiencias", "/desempeno"]);
  expect(hrefs(guide.groups[0].links)).toEqual(hrefs(commerce.groups[0].links));
  expect(commerce.action).toBeNull();
  expect(guide.action).toEqual({ label: "Reportar incidencia", href: "/incidencias/nueva" });
}

function officials(): void {
  expect(hrefs(navigationFor("rol_funcionario").groups[0].links)).toEqual(["/incidencias", "/reportes/afluencia-por-ruta"]);
  expect(hrefs(navigationFor("rol_ente").groups[0].links)).toEqual([
    "/reportes/conservacion-e-incidencias",
    "/reportes/afluencia-por-ruta",
  ]);
}

function describeNavigation(): void {
  it("el visitante tiene la barra superior de V02 a V08 y reporta incidencias", visitor);
  it("el administrador tiene la barra lateral de V13 a V18", admin);
  it("comercio y guía comparten V10, V11 y V20; solo el guía reporta incidencias (HU-19)", partners);
  it("el funcionario gestiona incidencias y ve RP-3; la institución ve RP-1 y RP-3", officials);
}

describe("navigationFor", describeNavigation);

function active(): void {
  expect(isActiveLink("/admin/vias", "/admin/vias")).toBe(true);
  expect(isActiveLink("/admin/vias/av-urdaneta", "/admin/vias")).toBe(true);
  expect(isActiveLink("/admin/vias-extra", "/admin/vias")).toBe(false);
  expect(isActiveLink("/incidencias/nueva", "/incidencias")).toBe(true);
}

function describeActive(): void {
  it("marca el enlace de la sección y sus subpáginas", active);
}

describe("isActiveLink", describeActive);
