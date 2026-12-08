# Tareas: reportes seguridad rutas

El estado de implementación se registra solo aquí. No existen pruebas ejecutadas de esta capacidad.

## T-01. Capa de datos

- [ ] Identificar las tablas de otras capacidades que se leen.
- [ ] Escribir las pruebas SQL de los criterios y confirmar RED.
- [ ] Implementar en `database/03_reglas/reportes-seguridad-rutas.sql` hasta GREEN y refactorizar.
- [ ] Otorgar privilegios a `rol_visitante` en `database/04_seguridad/reportes-seguridad-rutas.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/reportes-seguridad-rutas.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de VA-4 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V04 (Detalle de ruta) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de VA-4.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Operaciones de visitante e institución (PR #50)

RED `73881fe` ([SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47438866271)): ficha de hito inexistente. Primer intento GREEN `cd0e877` detectó incompatibilidad del tipo de retorno de la consulta de incidencias; `816289f` corrigió el tipo y reforzó aserciones, pero falló por delimitador de un bloque de prueba. GREEN `3c5955e` ([SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47439476338)): suite SQL completa. VA-4: umbrales literales, promedio de evaluaciones de ruta, incidencias activas en hitos/tramos de hitos y paradas; prueba verde y crítica roja, filtro de ruta privada. Sin valoraciones queda como propuesta verde sin incidencias, amarilla no crítica y roja crítica, pendiente de ratificación. Pendientes cobertura adicional, RLS selectivo y conexión a V04.
