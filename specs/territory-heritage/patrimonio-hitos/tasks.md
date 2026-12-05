# Tareas: patrimonio hitos

El estado de implementación se registra solo aquí. RED estructural observado en `36499fb` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46389503653)): la tabla hito no existe. GREEN estructural en `b9148fb` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46389698596)). RED de reglas en `d366309` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46389911048)), por permitir un hito sin categoría; GREEN de reglas en `920bdf3` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46390076643)). Pendientes rutinas CRUD/consulta, privilegios, datos persistentes, pruebas de concurrencia y referencias entrantes de movilidad.

## T-01. Capa de datos

- [x] Crear `hito`, `categoria`, `clasifica`, `ubicacion_geografica`, `registra`, `horario`, `abre`, `se_ubica_en` en `database/01_tablas/patrimonio-hitos.sql`.
- [x] Agregar sus claves foráneas en `database/02_claves/patrimonio-hitos.sql`.
- [x] Escribir las pruebas estructurales y de reglas de RR-13, RR-14, RR-74 a RR-79; confirmar RED/GREEN. RR-1 y RR-2 están representadas por NOT NULL y claves; ampliar sus casos negativos explícitos.
- [x] Implementar los triggers diferidos de RR-13, RR-14, RR-75, RR-77 y RR-79 y comprobar GREEN.
- [ ] Implementar las rutinas de negocio y revisar concurrencia; ampliar casos de regresión.
- [ ] Otorgar privilegios a `rol_visitante`, `rol_administrador` en `database/04_seguridad/patrimonio-hitos.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/patrimonio-hitos.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-01, HU-10.1, HU-10.2, HU-10.3, HU-10.4, HU-11.1, HU-11.2, HU-11.3, HU-11.4 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V03 (Ficha del hito), V14 (Hitos y eventos) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-01, HU-10.1, HU-10.2, HU-10.3, HU-10.4, HU-11.1, HU-11.2, HU-11.3, HU-11.4.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Administración patrimonial (PR #49)

RED `c6181d1` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/47438222525)): rutina de categorías inexistente. GREEN `7af2f00` ([CI SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47438430109)): operaciones administrativas, permisos y regresiones. No equivale a aceptación de todas las HU ni a conexión UI. 9 operaciones: 6 procedimientos, 3 funciones. Ficha visitante HU-01 y pruebas individuales restantes pendientes. Los catálogos compartidos no se borran al cambiar o eliminar un hito.

## Operaciones de visitante e institución (PR #50)

RED `73881fe` ([SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47438866271)): ficha de hito inexistente. Primer intento GREEN `cd0e877` detectó incompatibilidad del tipo de retorno de la consulta de incidencias; `816289f` corrigió el tipo y reforzó aserciones, pero falló por delimitador de un bloque de prueba. GREEN `3c5955e` ([SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47439476338)): suite SQL completa. HU-01: ficha integral con eventos y rutas visibles; se probó que una ruta dinámica privada ajena no aparece. Pendientes otros casos de aceptación, repositorio y V03.
