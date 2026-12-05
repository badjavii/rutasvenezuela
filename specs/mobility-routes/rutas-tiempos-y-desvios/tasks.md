# Tareas: rutas tiempos y desvios

El estado de implementación se registra solo aquí. Las dos consultas de la capa de datos tienen RED `76d66e7` y GREEN `fcaa0c6`, en `database/tests/rutas-tiempos-y-desvios-rutinas.sql`.

## T-01. Capa de datos

- [x] Identificar las tablas de otras capacidades que se leen (sección 8 de la spec).
- [x] Escribir las pruebas SQL de los criterios y confirmar RED (`76d66e7`): porcentajes, abandono, tiempos, rango de fechas, lista vacía, aviso preliminar, desvíos por modo y en los dos sentidos de `conecta`, vía cerrada, tramo bloqueado, guía adscrito y no adscrito, y ruta privada ajena.
- [x] Implementar en `database/03_reglas/rutas-tiempos-y-desvios.sql` hasta GREEN y refactorizar (`fcaa0c6`): `fn_tiempos_ruta` y `fn_desvios_ruta`, La visibilidad de la ruta la comprueba `fn_ruta_visible`, de rutas-gestion (RED `ae3c9da`, GREEN `b37a9b8`).
- [x] Otorgar privilegios a `rol_visitante`, `rol_guia` en `database/04_seguridad/rutas-tiempos-y-desvios.sql` (`fcaa0c6`). La prueba exige que VA-1 sea solo del visitante y VA-2 del visitante y el guía.
- [x] Cargar datos de prueba en `database/05_datos/rutas-tiempos-y-desvios.sql`: no hace falta un archivo propio; la demostración usa los recorridos de `rutas-recorridos.sql` y las incidencias de `movilidad-servicios-y-transbordos.sql` (RED `256857a`, GREEN `c955fb1`; contrato en `database/tests/datos-movilidad-rutas.sql`).

## T-02. Capa de aplicación

- [ ] Escribir las server actions de VA-1, VA-2 con `SET LOCAL ROLE`.
  - [x] VA-2 no tiene acciones: es una consulta que `web/server/repositories/trips.ts` hace con la sesión del visitante para cada recorrido en curso, con pruebas unitarias.
- [x] Agregar a `fn_desvios_ruta` el modo usado, las incidencias del tramo afectado y los tramos conectados con su motivo de descarte (RED y GREEN en `database/tests/rutas-tiempos-y-desvios-rutinas.sql`; decisión pendiente de confirmar, sección 8).
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V04 (Detalle de ruta), V06 (Recorrido en curso, historial y evaluar) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).
  - [x] Pestaña Tiempos reales (VA-1) de V04 conectada con `fn_tiempos_ruta` en `/rutas/estado/municipio/nombre/tiempos`.
  - [x] Tarjeta de desvío (VA-2) en `/mis-recorridos`: aviso preliminar, incidencia activa con los tramos conectados y su motivo, sin desvío, y selector de modo en una ruta fija (`?modo=`). Verificado de punta a punta contra el gestor local el 05/12/2026 con los datos demo.

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de VA-1, VA-2.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.
