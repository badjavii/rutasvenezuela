// Croquis de la secuencia de una ruta (V04). Proyección equirectangular: la longitud
// se acorta por el coseno de la latitud media, así un metro mide lo mismo en los dos
// ejes. Basta para un croquis de pocos kilómetros; no es un mapa.

export interface GeoPoint {
  latitude: number;
  longitude: number;
}

export interface SketchBox {
  width: number;
  height: number;
  padding: number;
}

export interface SketchPoint {
  x: number;
  y: number;
}

export function projectPoints(points: GeoPoint[], box: SketchBox): SketchPoint[] {
  if (points.length === 0) {
    return [];
  }
  let minLat = points[0].latitude;
  let maxLat = points[0].latitude;
  let minLon = points[0].longitude;
  let maxLon = points[0].longitude;
  for (const point of points) {
    minLat = Math.min(minLat, point.latitude);
    maxLat = Math.max(maxLat, point.latitude);
    minLon = Math.min(minLon, point.longitude);
    maxLon = Math.max(maxLon, point.longitude);
  }
  const shrink = Math.cos((((minLat + maxLat) / 2) * Math.PI) / 180);
  const spanX = (maxLon - minLon) * shrink;
  const spanY = maxLat - minLat;
  const usableWidth = box.width - 2 * box.padding;
  const usableHeight = box.height - 2 * box.padding;

  let scale = 0;
  if (spanX > 0 && spanY > 0) {
    scale = Math.min(usableWidth / spanX, usableHeight / spanY);
  } else if (spanX > 0) {
    scale = usableWidth / spanX;
  } else if (spanY > 0) {
    scale = usableHeight / spanY;
  }
  const offsetX = box.padding + (usableWidth - spanX * scale) / 2;
  const offsetY = box.padding + (usableHeight - spanY * scale) / 2;

  const projected: SketchPoint[] = [];
  for (const point of points) {
    projected.push({
      x: offsetX + (point.longitude - minLon) * shrink * scale,
      y: offsetY + (maxLat - point.latitude) * scale,
    });
  }
  return projected;
}
