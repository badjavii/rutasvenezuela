# Tareas: guias contrataciones

El estado de implementación se registra solo aquí. Tablas, claves y reglas: RED en PostgreSQL 18 local para el commit `d4d9fcc` (la relación `guia` todavía no existía) y GREEN para `35b8c57`. La prueba de mutación encontró tres casos sin cubrir (adscribir fuera de las zonas sin quitar una zona, reemplazar la ruta de una contratación y eliminar un guía solo adscrito o solo contratado); se agregaron en `d2a03ae`. Ahora quitar cualquiera de los trece triggers, los dos `CHECK`, el `UNIQUE` de RR-23 o cambiar la acción de seis claves foráneas hace fallar una prueba. Las claves foráneas hacia `cuenta` y `visitante` (Valeria), y desde `dirige` (Valeria), esperan esas tablas; las rutinas y los permisos siguen pendientes.

## T-01. Capa de datos

- [x] Crear `guia`, `cuenta_guia`, `guia_idioma`, `guia_especialidad`, `trabaja`, `sirve`, `contratacion`, `contrata_visitante`, `contrata_guia`, `contrata_ruta` en `database/01_tablas/guias-contrataciones.sql` (GREEN, `35b8c57`).
- [x] Agregar las claves foráneas hacia `guia`, `contratacion`, `municipio` y `ruta_fija` en `database/02_claves/guias-contrataciones.sql` (GREEN, `35b8c57`).
- [x] Agregar `cuenta_guia` → `cuenta` y `contrata_visitante` → `visitante` y probarlas (RED `a1035b7`, GREEN `3591917`).
- [x] Escribir las pruebas SQL de RR-23, RR-24, RR-25, RR-26, RR-37, RR-38, RR-39, RR-40, RR-41, RR-42, RR-43, RR-116, RR-117, RR-118 y confirmar RED (`d4d9fcc`; casos agregados en `d2a03ae`).
- [x] Implementar RR-37 a RR-43, RR-117 y RR-118 (triggers diferidos) en `database/03_reglas/guias-contrataciones.sql` (GREEN, `35b8c57`).
- [x] Escribir las rutinas de registrar, consultar, modificar y eliminar guías, adscribir y contratar (con `fn_visitante_actual()`, sección 8), y sus pruebas. Son nueve rutinas, llamadas como `app_rv` con el rol y la cuenta de cada actor (RED `339f986`, GREEN `05e43c6`, `database/tests/guias-contrataciones-rutinas.sql`). RR-117 y RR-118 pasaron a `fn_verificar_zona_guia` y `fn_verificar_contratacion_adscrita` para avisar en la misma llamada; los triggers diferidos las siguen llamando.
- [x] Otorgar privilegios a `rol_visitante`, `rol_administrador` en `database/04_seguridad/guias-contrataciones.sql` (`05e43c6`). La prueba exige que cada rutina la ejecute solo su rol y que compruebe la cuenta con su función de identidad.
- [x] Cargar datos de prueba en `database/05_datos/guias-contrataciones.sql`: cuatro guías completos y tres contrataciones de visitantes DEMO-S a guías adscritos (RED `256857a`, GREEN `c955fb1`; contrato en `database/tests/datos-movilidad-rutas.sql`).

## T-02. Capa de aplicación

- [x] Escribir las server actions de HU-29.1, HU-29.2, HU-29.3, HU-29.4, HU-28, VA-3 con `SET LOCAL ROLE`.
  - [x] HU-29: registrar, consultar, modificar y eliminar guías desde V18 (`web/server/repositories/guides.ts` y `web/server/actions/guides-admin.ts`; RED y GREEN en vitest). `fn_consultar_guias` amplía sus columnas: RED `463a88d`, GREEN `58c2c3c`. Suma las credenciales validadas (`valida`): RED `30bb11a`, GREEN `8cb98b2` en la base y RED `4e2375d`, GREEN `b4308f7` en la web.
  - [x] VA-3: contratar un guía adscrito desde V04 (`web/server/actions/guides.ts`).
  - [x] HU-28: adscribir y quitar guías desde el editor de V17 (`web/server/actions/fixed-routes.ts`).
- [x] Probar que un rol sin privilegio recibe el rechazo: las acciones rechazan otra sesión antes de llamar al gestor, y las pruebas SQL de privilegios cubren las rutinas.

## T-03. Capa de presentación

- [ ] Construir V18 (Actores), V17 (Rutas), V04 (Detalle de ruta) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).
  - [x] Pestaña Guías (VA-3) de V04 en `/rutas/estado/municipio/nombre/guias`.
  - [x] Pestaña Guías (HU-29) de V18 en `/admin/actores/guias`. Las demás pestañas de V18 son de Valeria.
  - [x] Guías adscritos (HU-28) en el editor de V17, `/admin/rutas`.

## T-04. Integración y regresión

- [x] Ejecutar los casos de aceptación de HU-29.1, HU-29.2, HU-29.3, HU-29.4, HU-28, VA-3. HU-29 con `DEMO-S-A`: registrar, combinación repetida, formulario incompleto, editar cambiando el RTN y la zona sin tocar la contraseña, eliminar, guía con ruta adscrita sin eliminar, edición inexistente y visitante sin permiso. HU-28 en la prueba de V17 y VA-3 en la de V04.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.
