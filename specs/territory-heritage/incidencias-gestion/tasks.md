# Tareas: incidencias gestion

El estado de implementación se registra solo aquí. Existe evidencia parcial de la fase estructural; consultar el registro al final.

## T-01. Capa de datos

- [x] Crear `incidencia`, `genera`, `afecta_hito`, `afecta_tramo`, `verifica`, `prorroga`, `cierra` en `database/01_tablas/incidencias-gestion.sql`.
- [x] Agregar las 8 claves foráneas hacia destinos disponibles.
- [x] Integrar las tres FK a CUENTA/FUNCIONARIO en el PR #25.
- [ ] Escribir las pruebas SQL de RR-5, RR-6, RR-7, RR-8, RR-18, RR-83, RR-84, RR-85, RR-86, RR-87, RR-88, RR-89, RR-90, RR-91, RR-92, RR-93 y confirmar RED.
- [ ] Implementar en `database/03_reglas/incidencias-gestion.sql` hasta GREEN y refactorizar.
- [ ] Otorgar privilegios a `rol_visitante`, `rol_guia`, `rol_ente`, `rol_funcionario` en `database/04_seguridad/incidencias-gestion.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/incidencias-gestion.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-19, HU-20, HU-36, HU-37 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V09 (Reportar incidencia), V12 (Gestión de incidencias) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-19, HU-20, HU-36, HU-37.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Registro de implementación estructural

Siete tablas creadas y ocho FK verificadas. RR-5/6/7/8 NOT NULL; RR-83/89 (fecha)/93 CHECK. RR-18/84/85/89/92 diferidas; RR-87/88 se verifican parcialmente (preliminar sin verificación ni cierre, descartada con verificación). Las regresiones también prueban que modificar CONECTA no invalida RR-85. Pendientes FK de GENERA, VERIFICA y CIERRA a actores; RR-86/87/88 en lo relativo a tipos de cuenta, RR-90 y RR-91 (tiempo); ampliar escenarios de prórroga, competencia y concurrencia. Rutinas y privilegios pendientes.

Evidencia compartida del PR #23: RED estructural `26b5dd7` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46432072128)), GREEN estructural `bc8085e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46432318768)); RED de participación `60b0fb5` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46433062867)) y GREEN `f7f542e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46433348429)).

Auditoría del contrato físico completo (30 relaciones y 33 FK disponibles) y regresiones de integración: RED `b01955e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46454917910)), que detectó RR-85 al eliminar CONECTA; GREEN `26f2eab` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46455184644)). La auditoría falló inicialmente por sintaxis de la prueba, corregida antes de observar RED. Los identificadores de actor de los fixtures son temporales, se revierten y se reemplazarán al integrar los actores reales.

## Avance del PR #25

Las 11 FK de incidencias están implementadas en la rama del PR. RR-86/87/88 se comprueban con identidades reales; RR-90 valida competencia institucional del funcionario de cierre. RR-91 se implementa en `fn_actualizar_vencimientos(fecha)` y `fn_sincronizar_incidencias()` con fecha de Venezuela. El job está en `database/jobs/incidencias-vencimientos.sql`; no se ha instalado en Supabase ni se ha probado pg_cron real. Se propone ejecución cada minuto, con latencia y recuperación ante fallas por verificar. La aprobación académica del mecanismo se registra en PR #24.

RED `db18b8a` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46460383791)): RR-86 permitía un ente generador. El primer intento GREEN `b33d869` falló por delimitador SQL; corregido en `2a8f0ee` ([CI GREEN](https://github.com/badjavii/rutasvenezuela/actions/runs/46460852539)). `631dacc` pasó SQL y concurrencia RR-13/16/91 ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46461060540)). `75ce667` reprodujo la carrera RR-85 ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46461401706)); también detectó un nombre de columna erróneo en la limpieza del fixture. Se incorporó bloqueo común de los tramos (`43f611e`) y se corrigió la limpieza; la verificación final queda en el PR. No se afirma cobertura exhaustiva de concurrencia ni de los demás niveles de aislamiento.

## Operaciones de visitante e institución (PR #50)

RED `73881fe` ([SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47438866271)): ficha de hito inexistente. Primer intento GREEN `cd0e877` detectó incompatibilidad del tipo de retorno de la consulta de incidencias; `816289f` corrigió el tipo y reforzó aserciones, pero falló por delimitador de un bloque de prueba. GREEN `3c5955e` ([SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47439476338)): suite SQL completa. HU-19/20/36/37: reporte con ID generado, listado competente, verificación, prórroga y cierre; se usa fecha de Venezuela y estado efectivo entre jobs. Se aplica provisionalmente competencia sobre alguno de los municipios afectados para verificar/prorrogar y se exige competencia para reportar como funcionario. Confirmar alcance para incidencias multiterritoriales; ampliar cobertura de tramos, guía, rechazo por competencia, descarte y concurrencia. Pendientes datos, RLS selectivo, repositorios y V09/V12.

## RLS selectivo (PR #59)

Políticas SELECT en incidencia y competencia, consultas bajo `rv_reader`, sin alterar la autorización explícita ni escrituras de `rv_owner`. Pruebas `database/tests/rls-selectivo.sql`: dos cuentas por rol con alcance distinto y contexto ausente. GREEN del commit `71c20f1e`: [SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47518499097), [documentación](https://github.com/badjavii/rutasvenezuela/actions/runs/47518499099), [web](https://github.com/badjavii/rutasvenezuela/actions/runs/47518499242) y [Docker](https://github.com/badjavii/rutasvenezuela/actions/runs/47518499157), cuatro exitosos. El commit de pruebas `40b28e19` precede a la implementación; no se observó una ejecución RED independiente. Pendiente revisión, integración y despliegue.
