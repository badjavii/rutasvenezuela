# Tareas: patrimonio eventos

El estado de implementación se registra solo aquí. RED estructural observado en `6844d21` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46390692621)): la tabla evento no existe. GREEN estructural en `d10fb43` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46390868332)): unicidad, dependencia del hito, modificaciones y eliminación aprobadas. Rutinas y permisos verificados en PR #32; seeds y aplicación pendientes.

## T-01. Capa de datos

- [x] Crear `evento` en `database/01_tablas/patrimonio-eventos.sql`.
- [x] Agregar sus claves foráneas en `database/02_claves/patrimonio-eventos.sql`.
- [x] Escribir pruebas estructurales y comprobar RED/GREEN.
- [x] Escribir pruebas de las rutinas y permisos.
- [x] Implementar en `database/03_reglas/patrimonio-eventos.sql` hasta GREEN y refactorizar.
- [x] Otorgar privilegios a `rol_administrador` en `database/04_seguridad/patrimonio-eventos.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/patrimonio-eventos.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-24.1, HU-24.2, HU-24.3, HU-24.4 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V14 (Hitos y eventos) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-24.1, HU-24.2, HU-24.3, HU-24.4.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Evidencia PR #32

RED `9b31d01` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46890909814)): falta `fn_administrador_actual()`. GREEN `d2edbf7` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46891049849)): operaciones CRUD, contexto de administrador, rechazo de identidad incorrecta, rol no autorizado y acceso directo. Pruebas con `SET SESSION AUTHORIZATION app_rv` y fixtures revertidos. No equivale a aceptación de interfaz ni carga persistente. Pendientes seeds y server actions.
