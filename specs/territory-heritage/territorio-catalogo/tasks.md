# Tareas: territorio catalogo

El estado de implementación se registra solo aquí. RED observado en CI: commit `ef17348`, la relación estado todavía no existía. GREEN observado en PostgreSQL 17 para el commit `fff4984` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/45542953133)); las pruebas de rutinas y permisos se verificaron en el PR #32.

## T-01. Capa de datos

- [x] Verificar en GREEN la creación de `estado`, `municipio`, `parroquia` en `database/01_tablas/territorio-catalogo.sql`.
- [x] Verificar en GREEN las claves foráneas en `database/02_claves/territorio-catalogo.sql`.
- [x] Escribir pruebas estructurales y confirmar RED (commit `ef17348`, [CI](https://github.com/badjavii/rutasvenezuela/actions/runs/45542856563)).
- [x] Escribir las pruebas SQL de rutinas y criterios restantes, y confirmar RED.
- [x] Implementar en `database/03_reglas/territorio-catalogo.sql` hasta GREEN y refactorizar.
- [x] Otorgar privilegios a `rol_administrador` en `database/04_seguridad/territorio-catalogo.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/territorio-catalogo.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-12.1, HU-12.2, HU-12.3, HU-12.4, HU-33.1, HU-33.2, HU-33.3, HU-33.4, HU-34.1, HU-34.2, HU-34.3, HU-34.4 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V13 (Territorio) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-12.1, HU-12.2, HU-12.3, HU-12.4, HU-33.1, HU-33.2, HU-33.3, HU-33.4, HU-34.1, HU-34.2, HU-34.3, HU-34.4.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Evidencia PR #32

RED `9b31d01` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46890909814)): falta `fn_administrador_actual()`. GREEN `d2edbf7` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46891049849)): operaciones CRUD, contexto de administrador, rechazo de identidad incorrecta, rol no autorizado y acceso directo. Pruebas con `SET SESSION AUTHORIZATION app_rv` y fixtures revertidos. No equivale a aceptación de interfaz ni carga persistente. Pendientes seeds y server actions.

## Muestra V13 (PR #45)

Navegación estado → municipio → parroquia, búsqueda, orden, paginación, registro y edición en Drawer y eliminación con ConfirmDelete. Respuestas simuladas de duplicados y dependencias, sin conexión a datos. UI-V13-01 a UI-V13-03 siguen pendientes de aceptación real. Reutiliza componentes y tokens existentes; falta conectar repositorios, sesión válida y rutinas de paginación/dependencias.
