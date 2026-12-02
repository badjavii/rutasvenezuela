<div align="center">

# RutasVenezuela : Web

<!-- Subtítulo -->
_Capas de presentación y de aplicación con Next.js_

<!-- Insignias -->
![Módulo](https://img.shields.io/badge/Módulo-Web-94e2d5?labelColor=181825&style=for-the-badge)
![Estado](https://img.shields.io/badge/Estado-En_desarrollo-f5c2e7?labelColor=181825&style=for-the-badge)

</div>

## Sobre el módulo

Aplicación Next.js (App Router, TypeScript) que reúne dos de las tres capas. La capa de datos vive en `database/`.

## Estructura prevista

```text
web/
├── app/               # Capa de presentación: páginas (server components)
├── components/        # Capa de presentación: componentes; los interactivos con "use client"
├── lib/               # Funciones puras sin servidor: formatos y horario semanal
└── server/            # Capa de aplicación: solo corre en el servidor
    ├── actions/       # Server actions ("use server"), un archivo por capacidad
    └── db/            # Conexión, sesión y transacción con SET LOCAL ROLE (import 'server-only')
```

## Reglas

- Sin reglas de negocio ni decisiones de permisos: las toma PostgreSQL con roles y `GRANT`.
- Cada operación: leer la sesión, abrir la transacción, `SET LOCAL ROLE`, llamar a la función o al procedimiento, devolver el resultado o el error del gestor.
- SQL directo con el driver de PostgreSQL, sin ORM y sin `supabase-js`.
- Las credenciales de la base de datos van en variables de entorno del servidor, nunca en el navegador.
- Todos los listados tabulares tienen búsqueda, ordenamiento por columna y paginación.

Ver [arquitectura](../docs/architecture.md) y [contratos por capa](../docs/development/layer-contracts.md).

## Instalación y uso

Requiere Node.js 24 o posterior. Next.js 16, React 19 y Tailwind CSS 4, con las versiones fijadas en `package.json` y `package-lock.json`.

```bash
cd web
npm install
cp .env.example .env.local   # completar DATABASE_URL (siempre app_rv)
npm run dev                  # http://localhost:3000
```

| Comando | Qué hace |
|---|---|
| `npm run lint` | ESLint con las reglas de las [convenciones TypeScript](../docs/development/typescript-style-guide.md) |
| `npm run typecheck` | Genera los tipos de rutas de Next.js (`next typegen`) y ejecuta `tsc --noEmit` |
| `npm test` | Pruebas sin base de datos (Vitest) |
| `npm run test:db` | Pruebas de `server/db` contra PostgreSQL como `app_rv`; requiere `RV_TEST_DATABASE_URL` hacia una base construida con `database/build.sql` |
| `npm run build` | Compilación de producción |

GitHub Actions ejecuta los cinco en cada PR (`.github/workflows/web.yml`).

## Acceso a datos

Toda operación protegida pasa por `withActor(sesion, operacion)` en `server/db/actor.ts`, que implementa `conActor` del [contrato de seguridad](../docs/development/security.md#3-contexto-de-ejecución):

```ts
import { withActor } from "@/server/db/actor";
import type { DatabaseClient } from "@/server/db/actor";

// fn_<accion> es un marcador: cada capacidad usa el nombre real de su rutina.
async function readRows(client: DatabaseClient): Promise<unknown[]> {
  const result = await client.query("SELECT * FROM rutasvzla.fn_<accion>($1)", [parameter]);
  return result.rows;
}

const rows = await withActor(session, readRows);
```

- Abre una transacción en una sola conexión, ejecuta `SET LOCAL ROLE` con el rol de la sesión y fija `app.id_cuenta` con `set_config(…, true)`; confirma al terminar.
- El rol sale de una lista blanca (`server/db/session.ts`); `parseSession` valida el valor que llega de la cookie y devuelve `null` si no es una sesión válida.
- Ante cualquier error hace `ROLLBACK` y propaga el error del gestor; si el `ROLLBACK` falla, descarta la conexión.
- El inicio de sesión (cookie firmada y `rol_autenticacion`) queda pendiente de los acuerdos de sesión del contrato.

## Presentación

Base compartida por las 21 vistas, tomada del prototipo de la primera entrega. Con `npm run dev`, la página `/muestra` reúne todos los componentes con datos de ejemplo; en producción esa ruta no existe.

| Pieza | Archivo | Uso |
|---|---|---|
| Colores, radios y fuentes | `app/globals.css`, `app/layout.tsx` | Clases de Tailwind con los tokens del prototipo: `bg-paper`, `text-ink`, `text-muted`, `border-line`, `bg-accent`, `bg-warn-soft`, `bg-crit-soft`… Fuentes Geist desde el paquete `geist`, sin descargas al compilar |
| Marco por rol | `components/layout/app-shell.tsx`, `navigation.ts` | `<AppShell role={sesion.role} user={…}>`: barra superior para visitante, guía, comercio, funcionario e institución; barra lateral para el administrador. Los enlaces de cada rol están en `navigationFor` |
| Listados | `components/data-table/data-table.tsx`, `server/lists.ts` | La página valida la URL con `parseListParams(searchParams, { sortable, defaultSort, pageSize })` y le pasa a la rutina `query`, `sort`, `direction`, `limit` y `offset`; `<DataTable>` dibuja búsqueda, orden por columna y paginación. Las columnas ordenables salen de una lista blanca |
| Horario semanal | `components/schedule/weekly-schedule.tsx`, `lib/schedule.ts` | `<WeeklySchedule name="horario" initialRows={groupSchedule(filas)}>` en V14, V16 y V18. Envía un campo `dia\|apertura\|cierre` por día marcado; la server action los lee con `decodeEntry` y el gestor rechaza los solapamientos |
| Formatos | `lib/format.ts` | `formatBolivars`, `formatNumber`, `formatDuration` (minutos), `formatDate`, `formatTime` |
| Piezas pequeñas | `components/ui/` | `PageHeader`, `Badge`, `Callout`, `EmptyState`, `Icon`, `buttonClass` |
| Páginas del sistema | `app/not-found.tsx`, `app/error.tsx`, `app/sin-permiso/page.tsx` | Página inexistente, error inesperado sin detalles del servidor y rol sin acceso |

Cada integrante construye las vistas de sus specs sobre esta base. Si una vista necesita un ícono o una variante nueva, se agrega al componente compartido en vez de copiarlo.

### Formularios y pestañas compartidos

| Pieza | Archivo | Uso |
|---|---|---|
| Pestañas | `components/ui/tab-links.tsx` | Cada pestaña es una subruta (`/rutas/x/paradas`), no un parámetro: `<TabLinks tabs={…} active="paradas" label="Secciones">` |
| Panel lateral | `components/forms/drawer.tsx` | Registrar y editar desde una tabla con `?registrar=1` o `?editar=<clave>`; al cerrar vuelve a la tabla |
| Eliminar | `components/forms/confirm-delete.tsx` | Pide confirmación y muestra en el mismo diálogo el rechazo del gestor |
| Elegir registros | `components/forms/multi-picker.tsx` | Varios registros de una lista cerrada (guías de una ruta, municipios de un guía); `field` le da estilo de campo |
| Lista de texto libre | `components/forms/text-list.tsx`, `lib/text-list.ts` | Idiomas o especialidades: agrega con Enter, sin repetidos ni más largo que la columna |
| Respuesta de una acción | `lib/form-state.ts` | `FormState` con `values` para no perder lo escrito cuando el gestor rechaza; `submittedOr` y `submittedListOr` |

### Muestras de las vistas

Solo en desarrollo, con datos de ejemplo y acciones que imitan las respuestas del gestor (en producción responden «No disponible.»). Las pestañas de otro integrante aparecen como «Pestaña pendiente».

| Muestra | Vista | Historias |
|---|---|---|
| `/muestra/v02` | Explorar rutas | HU-03 |
| `/muestra/v04` | Detalle de una ruta: servicios, paradas, tiempos reales y guías | HU-04, HU-05, HU-21, VA-1, VA-3 |
| `/muestra/v06` | Mis recorridos: en curso con desvíos e historial | HU-21, VA-2 |
| `/muestra/v07` | Mis rutas dinámicas | HU-25 |
| `/muestra/v16` | Vías, tramos y conexiones, paradas | HU-15, HU-16, HU-35 |
| `/muestra/v17` | Rutas fijas | HU-17, HU-28 |
| `/muestra/v18/guias` | Actores, pestaña Guías | HU-29 |
| `/muestra/v21` | Reporte de afluencia y calidad por ruta | RP-3 |

## Créditos

Módulo perteneciente al proyecto RutasVenezuela, desarrollado para la asignatura Sistemas de Bases de Datos de la UCAB.

## Estilo de código

Consultar [convenciones TypeScript](../docs/development/typescript-style-guide.md) antes de inicializar o escribir código de la aplicación. `npm run lint` aplica sus reglas.
