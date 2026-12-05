/**
 * @file ar-model.ts
 * @author Javier Otero
 * @brief Lectura y proyección de la malla triangular glTF de demostración.
 * @note Visor limitado: glTF 2.0, un primitive con POSITION float32,
 * índices uint16, buffer embebido y sin texturas ni animación.
 * No realiza seguimiento espacial, orientación del dispositivo ni anclaje AR real.
 */
export type Vertex = [number, number, number];
export interface Mesh { vertices: Vertex[]; triangles: [number, number, number][]; }
export interface Pose { azimuth: number; inclination: number; rotation: number; scale: number; }
export interface ProjectedFace { points: string; depth: number; color: string; }

function object(value: unknown): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) throw new Error("Objeto glTF inválido.");
  return value as Record<string, unknown>;
}
function array(value: unknown): unknown[] {
  if (!Array.isArray(value)) throw new Error("Colección glTF inválida.");
  return value;
}
function integer(value: unknown): number {
  if (typeof value !== "number" || !Number.isSafeInteger(value) || value < 0) throw new Error("Índice glTF inválido.");
  return value;
}

/**
 * Decodifica la malla local de demostración sin dependencias adicionales.
 * @param source - Documento glTF con buffer base64 embebido.
 * @returns Vértices y caras triangulares.
 * @throws Error ante un formato no soportado o fuera de límites.
 */
export function decodeDemoMesh(source: unknown): Mesh {
  const root = object(source);
  if (object(root.asset).version !== "2.0") throw new Error("Versión glTF no soportada.");
  const buffers = array(root.buffers);
  if (buffers.length !== 1) throw new Error("Solo se admite un buffer embebido.");
  const buffer = object(buffers[0]);
  const uri = buffer.uri;
  if (typeof uri !== "string" || !uri.startsWith("data:application/octet-stream;base64,") || uri.length > 200000) {
    throw new Error("Buffer de muestra no soportado.");
  }
  const decoded = atob(uri.slice(uri.indexOf(",") + 1));
  const bytes = new Uint8Array(decoded.length);
  for (let i = 0; i < decoded.length; i++) bytes[i] = decoded.charCodeAt(i);
  if (integer(buffer.byteLength) !== bytes.length) throw new Error("Tamaño de buffer inválido.");
  const data = new DataView(bytes.buffer);
  const meshes = array(root.meshes);
  if (meshes.length !== 1) throw new Error("Solo se admite una malla.");
  const primitives = array(object(meshes[0]).primitives);
  if (primitives.length !== 1) throw new Error("Solo se admite una primitiva.");
  const primitive = object(primitives[0]);
  if (primitive.mode !== undefined && primitive.mode !== 4) throw new Error("Solo se admiten triángulos.");
  const accessors = array(root.accessors);
  const views = array(root.bufferViews);
  const position = object(accessors[integer(object(primitive.attributes).POSITION)]);
  const indices = object(accessors[integer(primitive.indices)]);
  if (position.componentType !== 5126 || position.type !== "VEC3" || indices.componentType !== 5123 || indices.type !== "SCALAR") {
    throw new Error("Formato de vértices no soportado.");
  }
  function region(accessor: Record<string, unknown>, width: number): { start: number; count: number } {
    const view = object(views[integer(accessor.bufferView)]);
    const offset = integer(view.byteOffset ?? 0);
    const length = integer(view.byteLength);
    const relative = integer(accessor.byteOffset ?? 0);
    const count = integer(accessor.count);
    if (view.buffer !== 0 || view.byteStride !== undefined || accessor.sparse !== undefined ||
        count > 10000 || offset + length > bytes.length || relative + count * width > length) {
      throw new Error("Región de malla inválida.");
    }
    return { start: offset + relative, count: count };
  }
  const vertices: Vertex[] = [];
  const triangles: [number, number, number][] = [];
  const positions = region(position, 12);
  const faces = region(indices, 2);
  if (faces.count % 3 !== 0) throw new Error("Índices incompletos.");
  for (let i = 0; i < positions.count; i++) {
    const at = positions.start + i * 12;
    const vertex: Vertex = [data.getFloat32(at, true), data.getFloat32(at + 4, true), data.getFloat32(at + 8, true)];
    for (const coordinate of vertex) if (!Number.isFinite(coordinate)) throw new Error("Coordenada no finita.");
    vertices.push(vertex);
  }
  for (let i = 0; i < faces.count; i += 3) {
    const at = faces.start + i * 2;
    const triangle: [number, number, number] = [data.getUint16(at, true), data.getUint16(at + 2, true), data.getUint16(at + 4, true)];
    for (const index of triangle) if (index >= vertices.length) throw new Error("Vértice inexistente.");
    triangles.push(triangle);
  }
  return { vertices: vertices, triangles: triangles };
}

function radians(value: number): number { return value * Math.PI / 180; }

/**
 * Proyecta la malla en perspectiva sobre un lienzo SVG de 320 x 280.
 * @param mesh - Malla local decodificada.
 * @param pose - Orientación y escala del anclaje.
 * @param orbit - Rotación manual del visor.
 * @returns Caras ordenadas de atrás hacia delante.
 */
export function projectDemoMesh(mesh: Mesh, pose: Pose, orbit: number): ProjectedFace[] {
  const yaw = radians(pose.azimuth + orbit);
  const pitch = radians(pose.inclination + 20);
  const roll = radians(pose.rotation);
  // Limitar la escala visual del visor, no la escala persistida en PostgreSQL.
  const scale = Math.max(0.15, Math.min(2, pose.scale));
  function transform(vertex: Vertex): Vertex {
    const x = vertex[0] * Math.cos(yaw) + vertex[2] * Math.sin(yaw);
    const z = -vertex[0] * Math.sin(yaw) + vertex[2] * Math.cos(yaw);
    const y = vertex[1] * Math.cos(pitch) - z * Math.sin(pitch);
    const depth = vertex[1] * Math.sin(pitch) + z * Math.cos(pitch);
    const rx = x * Math.cos(roll) - y * Math.sin(roll);
    const ry = x * Math.sin(roll) + y * Math.cos(roll);
    const factor = 150 * scale / Math.max(1, 4 + depth);
    return [160 + rx * factor, 140 - ry * factor, depth];
  }
  const vertices = mesh.vertices.map(transform);
  const colors = ["#175C48", "#26876A", "#3FA487", "#84C8B3", "#B4DDCF", "#276653"];
  const faces: ProjectedFace[] = [];
  for (let i = 0; i < mesh.triangles.length; i++) {
    const triangle = mesh.triangles[i];
    const a = vertices[triangle[0]], b = vertices[triangle[1]], c = vertices[triangle[2]];
    faces.push({ points: a.slice(0,2).join(",") + " " + b.slice(0,2).join(",") + " " + c.slice(0,2).join(","),
      depth: (a[2] + b[2] + c[2]) / 3, color: colors[Math.floor(i / 2) % colors.length] });
  }
  function compare(a: ProjectedFace, b: ProjectedFace): number { return b.depth - a.depth; }
  return faces.sort(compare);
}

/** @brief Solo permite enlaces informativos HTTP(S); evita esquemas ejecutables. */
export function safeInformationLink(value: string): string | null {
  try {
    const url = new URL(value);
    if (url.protocol === "https:" || url.protocol === "http:") return url.href;
  } catch { return null; }
  return null;
}
