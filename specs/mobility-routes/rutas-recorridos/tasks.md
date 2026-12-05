# Tareas: rutas recorridos

El estado de implementación se registra solo aquí. Tablas, claves y reglas: RED en PostgreSQL 18 local para el commit `5929e31` (la relación `recorrido` todavía no existía) y GREEN para `a83eb99`. Ajuste a la sección 8: los renombres que llegan por `ON UPDATE CASCADE` re-verificaban RR-112, RR-114 y RR-115 contra la ruta actual; ahora las reglas se revisan solo al iniciar, registrar un paso o terminar (RED `9cd94c3`, GREEN `56ba4a3`). Quitar cualquiera de los nueve triggers o de los tres `CHECK` hace fallar una prueba. Las claves foráneas hacia `visitante` (Valeria) y `hito` (Javier), y desde `respaldada_por` (Javier), esperan esas tablas; las rutinas y los permisos están desde `5da1331`.

## T-01. Capa de datos

- [x] Crear `recorrido`, `realiza`, `sobre`, `transita` en `database/01_tablas/rutas-recorridos.sql` (GREEN, `a83eb99`).
- [x] Agregar las claves foráneas hacia `recorrido` y `ruta_turistica` en `database/02_claves/rutas-recorridos.sql` (GREEN, `a83eb99`).
- [x] Agregar `realiza` → `visitante` y probarla (RED `a1035b7`, GREEN `3591917`).
- [x] Agregar `transita` → `hito` y probarla (RED `df5a7f1`, GREEN `324d86c`). La prueba de renombrar un hito deja de hacer la cascada a mano.
- [x] Escribir las pruebas SQL de RR-27, RR-28, RR-44, RR-45, RR-112, RR-113, RR-114, RR-115 y confirmar RED (`5929e31`).
- [x] Implementar RR-44, RR-45, RR-112 y RR-115 (triggers diferidos) y RR-114 en `database/03_reglas/rutas-recorridos.sql` (GREEN, `a83eb99`; solo al escribir el recorrido, `56ba4a3`).
- [x] Escribir las rutinas de iniciar, registrar un paso, terminar y listar recorridos, con la hora del gestor y la autorización por registro de la sección 8, y sus pruebas: `sp_iniciar_recorrido`, `sp_registrar_paso`, `sp_terminar_recorrido`, `fn_consultar_mis_recorridos` y `fn_consultar_mi_recorrido`, llamadas como `app_rv` con el rol de visitante (RED `c976ad8`, GREEN `5da1331`, `database/tests/rutas-recorridos-rutinas.sql`). RR-115 pasó a `fn_verificar_recorrido_completo` para avisar al terminar; el trigger diferido la sigue llamando.
- [x] Otorgar privilegios a `rol_visitante` en `database/04_seguridad/rutas-recorridos.sql` (`5da1331`). La prueba exige que solo el visitante ejecute las cinco rutinas.
- [x] Cargar datos de prueba en `database/05_datos/rutas-recorridos.sql`: diez recorridos de visitantes DEMO-S en tres rutas fijas y una dinámica pública, completados, abandonados y uno en curso, de noviembre a diciembre (RED `256857a`, GREEN `c955fb1`; contrato en `database/tests/datos-movilidad-rutas.sql`).

## T-02. Capa de aplicación

- [x] Escribir las server actions de HU-21 con `SET LOCAL ROLE`: iniciar desde V04 (lleva a Mis recorridos), registrar el paso por un hito y terminar como completado o abandonado (`web/server/actions/trips.ts`, `web/server/repositories/trips.ts`, con pruebas unitarias).
- [x] Agregar a `fn_consultar_mis_recorridos` el tipo de ruta, el total de hitos y el tiempo transcurrido de un recorrido en curso (RED y GREEN en `database/tests/rutas-recorridos-rutinas.sql`; decisión pendiente de confirmar, sección 8).
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V06 (Recorrido en curso, historial y evaluar) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).
  - [x] En curso (`/mis-recorridos`): progreso por hitos, «Pasé por aquí», terminar y abandonar. Verificado de punta a punta contra el gestor local el 05/12/2026: paso repetido, completar con hitos pendientes, abandonar y recorrido de otro visitante.
  - [x] Historial (`/mis-recorridos/historial`), ordenable y paginado.
  - [x] Tarjeta de desvío (VA-2), una por tramo afectado de la ruta.
  - Evaluar (`/mis-recorridos/evaluar`, HU-22) es de Javier.

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-21.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.
