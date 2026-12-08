# Tareas: rutas gestion

El estado de implementación se registra solo aquí. Tablas, claves y reglas: RED en PostgreSQL 18 local para el commit `ff6f1d5` (la relación `ruta_turistica` todavía no existía) y GREEN para `1925caf`. Quitar cualquiera de los diez triggers o de las seis restricciones hace fallar una prueba. Las claves foráneas hacia `hito` (Javier) y `visitante` (Valeria), y desde `sobre`, `sirve`, `contrata_ruta`, `transcurre` y `evalua_ruta`, esperan esas tablas; las rutinas y los permisos están desde `df7655b`.

## T-01. Capa de datos

- [x] Crear `ruta_turistica`, `ruta_fija`, `ruta_dinamica`, `conforma`, `usa`, `crea` en `database/01_tablas/rutas-gestion.sql` (GREEN, `1925caf`). `nivel_dificultad` quedó sin `CHECK` porque el informe no define sus valores; el 02/12/2026 se aprobaron `baja`, `media` y `alta` (RED `d56dfee`).
- [x] Agregar las claves foráneas hacia `municipio`, `ruta_turistica`, `ruta_dinamica` y `parada_transporte` en `database/02_claves/rutas-gestion.sql` (GREEN, `1925caf`).
- [x] Agregar `crea` → `visitante` y probarla (RED `a1035b7`, GREEN `3591917`).
- [x] Agregar `conforma` → `hito` y probarla (RED `df5a7f1`, GREEN `324d86c`).
- [x] La prueba de HU-33.3 deja de mover a mano el municipio del hito y pasa a `database/tests/renombrar-municipio.sql`, con datos confirmados (`324d86c`).
- [x] Escribir las pruebas SQL de RR-22, RR-34, RR-35, RR-36, RR-106, RR-107, RR-108, RR-109, RR-110, RR-111 y confirmar RED (`ff6f1d5`).
- [x] Implementar RR-34, RR-35, RR-36, RR-108, RR-109, RR-110 y RR-111 (triggers diferidos; RR-111 pasó de `CHECK` a la verificación diferida en `4d004f4`, para que una cascada al renombrar un municipio no la rompa a medias) y RR-107 en `database/03_reglas/rutas-gestion.sql` (GREEN, `1925caf`).
- [x] Escribir las rutinas de registrar, consultar, modificar y eliminar rutas, con la autorización por registro de la sección 8, y sus pruebas: once rutinas para HU-03, HU-17.1 a HU-17.4 y HU-25.1 a HU-25.4, llamadas como `app_rv` con el rol y la cuenta de cada actor (RED `20df1ff`, GREEN `df7655b`, `database/tests/rutas-gestion-rutinas.sql`).
- [x] Otorgar privilegios a `rol_visitante`, `rol_administrador` en `database/04_seguridad/rutas-gestion.sql` (`df7655b`). La prueba exige que cada rutina la ejecute solo su rol y que compruebe la cuenta con su función de identidad.
- [x] Cargar datos de prueba en `database/05_datos/rutas-gestion.sql`: cuatro rutas fijas con hitos y paradas, y dos dinámicas de visitantes de apoyo DEMO-S, una pública y una privada (RED `256857a`, GREEN `c955fb1`; contrato en `database/tests/datos-movilidad-rutas.sql`).
- [x] Unificar en `fn_ruta_visible` la regla de qué rutas puede consultar o recorrer el visitante o el guía, que usan HU-04, HU-05, VA-1 y VA-2 (RED `ae3c9da`, GREEN `b37a9b8`). Es interna: ningún rol la ejecuta.
- [x] Dar a V02 el origen, los hitos de la categoría, la calificación y el autor de cada ruta, y las opciones de filtro del visitante (`fn_categorias_explorar`, `fn_territorios_explorar`) (RED `872eb1c`, GREEN `2665b4a`).

## T-02. Capa de aplicación

- [x] Leer HU-03 desde `web/server/repositories/routes.ts` con la sesión del visitante (RED `1c9f5ff`, GREEN `c572541`).
- [ ] Escribir las server actions de HU-03, HU-17.1, HU-17.2, HU-17.3, HU-17.4, HU-25.1, HU-25.2, HU-25.3, HU-25.4 con `SET LOCAL ROLE`.
  - [x] HU-17.1 a HU-17.4: `web/server/actions/fixed-routes.ts` y `web/server/repositories/fixed-routes.ts`, con pruebas unitarias; registrar y modificar adscriben o quitan guías (HU-28) en la misma transacción.
  - [x] HU-25.1 a HU-25.4: `web/server/repositories/my-routes.ts` (RED `7bf33ae`, GREEN `0a32abd`) y `web/server/actions/my-routes.ts` (RED `1d5217e`, GREEN `8e1580f`), con pruebas unitarias.
- [x] Agregar `fn_elementos_ruta_fija` para los hitos y paradas de la secuencia (RED y GREEN en `database/tests/rutas-gestion-rutinas.sql`; decisión pendiente de confirmar, sección 8).
- [x] Contar los recorridos de cada ruta propia y agregar `fn_hitos_ruta_dinamica` para V07 (RED `29441b7`, GREEN `32fca05`; decisión pendiente de confirmar, sección 8).
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [x] Conectar V02 (Explorar rutas) en `/explorar` con los datos del gestor (`c572541`).
- [x] Conectar la cabecera y la secuencia de V04 (Detalle de ruta) en `/rutas/estado/municipio/nombre` con `fn_detalle_ruta`.
- [ ] Construir V02 (Explorar rutas), V17 (Rutas), V07 (Mis rutas) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).
  - [x] V17 (Rutas fijas) en `/admin/rutas`. Verificado de punta a punta contra el gestor local el 05/12/2026: registrar, nombre repetido, guía fuera de zona (RR-117), renombrar y quitar un guía, eliminar, eliminar con historial, ruta inexistente y visitante sin permiso.
  - [x] V07 (Mis rutas) en `/mis-rutas` (`eae3e6b`). Verificado de punta a punta contra el gestor local el 05/12/2026 con DEMO-S-V1 y DEMO-S-V2: lista con recorridos, registrar, nombre repetido, hito repetido, campos inválidos, editar con hitos en orden, cambiar origen y quitar detalles, eliminar con recorridos, eliminar, ruta de otro visitante y administrador sin permiso.

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-03, HU-17.1, HU-17.2, HU-17.3, HU-17.4, HU-25.1, HU-25.2, HU-25.3, HU-25.4.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.
