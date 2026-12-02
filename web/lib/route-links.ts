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
