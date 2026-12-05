# Tareas: reportes conservacion

El estado de implementación se registra solo aquí. No existen pruebas ejecutadas de esta capacidad.

## T-01. Capa de datos

- [ ] Identificar las tablas de otras capacidades que se leen.
- [ ] Escribir las pruebas SQL de los criterios y confirmar RED.
- [ ] Implementar en `database/03_reglas/reportes-conservacion.sql` hasta GREEN y refactorizar.
- [ ] Otorgar privilegios a `rol_ente` en `database/04_seguridad/reportes-conservacion.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/reportes-conservacion.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de RP-1 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V19 (RP-1 Conservación e incidencias) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de RP-1.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Operaciones de visitante e institución (PR #50)

RED `73881fe` ([SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47438866271)): ficha de hito inexistente. Primer intento GREEN `cd0e877` detectó incompatibilidad del tipo de retorno de la consulta de incidencias; `816289f` corrigió el tipo y reforzó aserciones, pero falló por delimitador de un bloque de prueba. GREEN `3c5955e` ([SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47439476338)): suite SQL completa. RP-1: cuenta hitos por estado operativo, incidencias activas/críticas distintas y promedio de días en resueltas, filtrando por territorio y competencia. Pruebas de agregación y territorio ajeno. Pendientes cobertura de promedios y sin datos, RLS selectivo, repositorio y V19.

## RLS selectivo (PR #59)

Políticas SELECT en incidencia y competencia, consultas bajo `rv_reader`, sin alterar la autorización explícita ni escrituras de `rv_owner`. Pruebas `database/tests/rls-selectivo.sql`: dos cuentas por rol con alcance distinto y contexto ausente. GREEN del commit `71c20f1e`: [SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47518499097), [documentación](https://github.com/badjavii/rutasvenezuela/actions/runs/47518499099), [web](https://github.com/badjavii/rutasvenezuela/actions/runs/47518499242) y [Docker](https://github.com/badjavii/rutasvenezuela/actions/runs/47518499157), cuatro exitosos. El commit de pruebas `40b28e19` precede a la implementación; no se observó una ejecución RED independiente. Pendiente revisión, integración y despliegue.
