# Tareas: movilidad paradas

El estado de implementación se registra solo aquí. Tablas, claves y reglas: RED en PostgreSQL 18 local para el commit `51374d9` (la relación `parada_transporte` todavía no existía) y GREEN para `6fab451`. Quitar cualquiera de los ocho triggers, o la excepción de `ON UPDATE CASCADE` de la vía habilitada, hace fallar una prueba. Las claves foráneas hacia `ubicacion_geografica`, `horario` e `hito` (Javier) y desde `usa` esperan esas tablas; las rutinas y los permisos siguen pendientes.

## T-01. Capa de datos

- [x] Crear `parada_transporte`, `equipamiento_urbano`, `se_localiza`, `esta_en`, `funciona`, `cercana` en `database/01_tablas/movilidad-paradas.sql` (GREEN, `6fab451`). `nivel_adecuacion` quedó sin `CHECK` porque el informe no define sus valores; el 02/12/2026 se aprobaron `baja`, `media` y `alta` (RED `d56dfee`).
- [x] Agregar las claves foráneas hacia `parada_transporte` y `tramo` en `database/02_claves/movilidad-paradas.sql` (GREEN, `6fab451`).
- [x] Agregar `se_localiza` → `ubicacion_geografica`, `funciona` → `horario` y `cercana` → `hito` y probarlas (RED `df5a7f1`, GREEN `324d86c`).
- [x] Escribir las pruebas SQL de RR-20, RR-21, RR-31, RR-32, RR-33, RR-101, RR-104, RR-105 y de la vía habilitada (HU-16.1, criterio 6) y confirmar RED (`51374d9`).
- [x] Probar HU-16.4, criterio 2 (en las pruebas de rutas-gestion, `1925caf`).
- [x] Implementar RR-31, RR-32 y RR-33 (triggers diferidos), RR-101 y la vía habilitada en `database/03_reglas/movilidad-paradas.sql` (GREEN, `6fab451`).
- [x] Escribir las rutinas de registrar, consultar, modificar y eliminar paradas, con sus pruebas: RED `483c140`, GREEN `d555e4f` (verificado en PostgreSQL 17 local con una `fn_administrador_actual()` provisional que no entra al repositorio; en la CI falla hasta que Valeria integre actores-identidades), privilegios efectivos `d233306`.
- [x] Otorgar privilegios a `rol_administrador` en `database/04_seguridad/movilidad-paradas.sql` (`d555e4f`).
- [x] Cargar datos de prueba en `database/05_datos/movilidad-paradas.sql`: 13 paradas de las cuatro modalidades; la del Puente Guaire queda en una vía cerrada después de registrarla. RED `4a2452b` (faltaban las vías), GREEN `11bac47`: `build.sql` y `test.sql` en PostgreSQL 17 local, con y sin datos (`-v load_demo_data=false`).

## T-02. Capa de aplicación

- [x] Escribir las server actions de HU-16.1, HU-16.2, HU-16.3, HU-16.4 con `SET LOCAL ROLE` (`web/server/repositories/stops.ts` y `web/server/actions/stops.ts`; RED y GREEN en vitest). `fn_consultar_paradas` amplía sus columnas: RED `64c7193`, GREEN `fd94717`.
- [x] Probar que un rol sin privilegio recibe el rechazo: las acciones rechazan otra sesión antes de llamar al gestor, y las pruebas SQL de privilegios cubren las rutinas.

## T-03. Capa de presentación

- [x] Construir V16 (Vías y paradas) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv): pestaña Paradas en `/admin/vias/paradas`.

## T-04. Integración y regresión

- [x] Ejecutar los casos de aceptación de HU-16.1, HU-16.2, HU-16.3, HU-16.4: prueba de punta a punta con `DEMO-S-A` (registrar con horario, equipamiento e hito cercano; código repetido; vía cerrada; franjas cruzadas; tarifa y latitud inválidas; editar cambiando código, tramo, horario y quitando el hito; parada usada por una ruta; eliminar; edición inexistente y visitante sin permiso).
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.
