// Clave de una ruta turística en el modelo: estado y municipio de origen, y nombre
// (pk_ruta_turistica). El detalle de la ruta (V04) vive en /rutas/estado/municipio/nombre.

export interface RouteKey {
  state: string;
  municipality: string;
  name: string;
}

export function routeHref(key: RouteKey): string {
  return "/rutas/" + encodeURIComponent(key.state) + "/" + encodeURIComponent(key.municipality) + "/" + encodeURIComponent(key.name);
}

// Abrir una ruta en su editor (V07, V17): la misma página con la clave en la URL.
export function routeEditHref(basePath: string, key: RouteKey): string {
  const search = new URLSearchParams({ estado: key.state, municipio: key.municipality, ruta: key.name });
  return basePath + "?" + search.toString();
}
