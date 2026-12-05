# Tareas: movilidad vias y tramos

El estado de implementación se registra solo aquí. Pruebas estructurales: RED en PostgreSQL 18 local para el commit `3e4ea47` (la relación `via` todavía no existía) y GREEN para `be59af0`, confirmado también en PostgreSQL 17 por el [CI del PR #14](https://github.com/badjavii/rutasvenezuela/actions/runs/46111936506). El CI solo corre en el PR, sobre su último commit. RR-29 y RR-30: RED en PostgreSQL 18 local para `6f5dfce` (se aceptó una vía sin tramos) y GREEN para `e95b135`; quitar cualquiera de los cuatro triggers hace fallar una prueba, y un `COMMIT` real de una vía sin tramo se rechaza. Las rutinas y los permisos siguen pendientes.

## T-01. Capa de datos

- [x] Crear `via`, `via_modo`, `tramo`, `conecta` en `database/01_tablas/movilidad-vias-y-tramos.sql` (GREEN, `be59af0`).
- [x] Agregar sus claves foráneas en `database/02_claves/movilidad-vias-y-tramos.sql` (GREEN, `be59af0`).
- [x] Escribir las pruebas estructurales (RR-102, RR-103, claves y acciones referenciales de HU-15.4 y HU-35.4, criterio 1) y confirmar RED (`3e4ea47`).
- [x] Escribir las pruebas SQL de RR-29 y RR-30 y confirmar RED (`6f5dfce`).
- [x] Escribir las pruebas SQL de las rutinas (registrar, consultar, modificar y eliminar vías y tramos) y confirmar RED (`483c140`: las rutinas no existían). Se ejecutan como `app_rv` con `rol_administrador` y la cuenta del administrador.
- [x] Probar HU-15.4 y HU-35.4, criterio 2, para paradas (`esta_en`, en las pruebas de movilidad-paradas, `6fab451`).
- [x] Probar HU-15.4 y HU-35.4, criterio 2, para incidencias e hitos (`afecta_tramo` y `se_ubica_en`, Javier) (`ccf34ba`). Pasó al primer intento porque `fk_afecta_tramo_tramo` y `fk_se_ubica_en_tramo` ya tenían `ON DELETE RESTRICT`; en lugar de RED se comprobó que la prueba falla si cualquiera de las dos pasa a `CASCADE`.
- [x] Implementar RR-29 y RR-30 en `database/03_reglas/movilidad-vias-y-tramos.sql` con triggers de restricción diferidos (GREEN, `e95b135`).
- [x] Implementar las rutinas en `database/03_reglas/movilidad-vias-y-tramos.sql` hasta GREEN (`d555e4f`, verificado en PostgreSQL 17 local con una `fn_administrador_actual()` provisional que no entra al repositorio; en la CI falla hasta que Valeria integre actores-identidades). De 11 mutantes de las rutinas y sus privilegios sobrevivieron 2 (un GRANT de más y una rutina sin comprobar la cuenta); los mata la prueba de privilegios efectivos (`d233306`).
- [x] Otorgar privilegios a `rol_administrador` en `database/04_seguridad/movilidad-vias-y-tramos.sql` (`d555e4f`).
- [x] Cargar datos de prueba en `database/05_datos/movilidad-vias-y-tramos.sql`: 13 vías de seis tipos, 26 tramos y 19 conexiones. RED `4a2452b` (faltaban las vías), GREEN `11bac47`: `build.sql` y `test.sql` en PostgreSQL 17 local, con y sin datos (`-v load_demo_data=false`).

## T-02. Capa de aplicación

- [x] Escribir las server actions de HU-15.1, HU-15.2, HU-15.3, HU-15.4, HU-35.1, HU-35.2, HU-35.3, HU-35.4 con `SET LOCAL ROLE` (`web/server/repositories/roads.ts` y `web/server/actions/roads.ts`; RED y GREEN en vitest). `fn_consultar_vias` amplía sus columnas: RED `2f66e02`, GREEN `7ec0f42`.
- [x] Probar que un rol sin privilegio recibe el rechazo: las acciones rechazan otra sesión antes de llamar al gestor, y las pruebas SQL de privilegios cubren las rutinas.

## T-03. Capa de presentación

- [x] Construir V16 (Vías y paradas) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv). Pestañas Vías y Tramos y conexiones (`/admin/vias` y `/admin/vias/tramos`); Paradas en `movilidad-paradas`.

## T-04. Integración y regresión

- [x] Ejecutar los casos de aceptación de HU-15.1, HU-15.2, HU-15.3, HU-15.4, HU-35.1, HU-35.2, HU-35.3, HU-35.4: prueba de punta a punta con `DEMO-S-A` contra el servidor de producción local y la base de demostración (registrar, repetida, sin modos, renombrar, agregar tramo, conectar, conexión consigo mismo, eliminar tramo, último tramo, tramo con parada, vía con paradas sin eliminar, eliminar vía, edición inexistente y visitante sin permiso).
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.
