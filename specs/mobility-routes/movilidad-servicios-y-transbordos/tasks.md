# Tareas: movilidad servicios y transbordos

El estado de implementación se registra solo aquí. Las dos consultas de la capa de datos tienen RED `0c333b2` y GREEN `45dd506`, en `database/tests/movilidad-servicios-y-transbordos-rutinas.sql`.

## T-01. Capa de datos

- [x] Identificar las tablas de otras capacidades que se leen (sección 8 de la spec).
- [x] Escribir las pruebas SQL de los criterios y confirmar RED (`0c333b2`): distancia desde el inicio y desde la posición, elevación, modos, lista vacía, incidencias por tramo y en los dos sentidos de `conecta`, cierre total y ruta privada ajena.
- [x] Implementar en `database/03_reglas/movilidad-servicios-y-transbordos.sql` hasta GREEN y refactorizar (`45dd506`): `fn_servicios_en_ruta` y `fn_paradas_transbordo`, con las internas `fn_distancia_m` y `fn_puntos_ruta`. La visibilidad de la ruta la comprueba `fn_ruta_visible`, de rutas-gestion (RED `ae3c9da`, GREEN `b37a9b8`).
- [x] Otorgar privilegios a `rol_visitante` en `database/04_seguridad/movilidad-servicios-y-transbordos.sql` (`45dd506`). La prueba exige que solo el visitante ejecute las dos consultas.
- [x] Cargar datos de prueba en `database/05_datos/movilidad-servicios-y-transbordos.sql`: una incidencia activa y una preliminar en tramos de paradas de ruta; los comercios de las tres tipologías cerca de las rutas están en `demo-dependencias-sebastian.sql` (RED `256857a`, GREEN `c955fb1`; contrato en `database/tests/datos-movilidad-rutas.sql`).

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-04, HU-05 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V04 (Detalle de ruta) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).
  - [x] Pestaña Servicios (HU-04) conectada con `fn_servicios_en_ruta` en `/rutas/estado/municipio/nombre`.
  - [x] Pestaña Paradas (HU-05) conectada con `fn_paradas_transbordo` en `/rutas/estado/municipio/nombre/paradas`.

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-04, HU-05.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.
