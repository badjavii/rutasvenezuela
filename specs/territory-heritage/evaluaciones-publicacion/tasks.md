# Tareas: evaluaciones publicacion

El estado de implementación se registra solo aquí. Existe evidencia parcial de la fase estructural; consultar el registro al final.

## T-01. Capa de datos

- [x] Crear `evaluacion_experiencia`, `respaldada_por`, `evalua_hito`, `evalua_ruta` en `database/01_tablas/evaluaciones-publicacion.sql`.
- [x] Agregar sus claves foráneas en `database/02_claves/evaluaciones-publicacion.sql`.
- [ ] Escribir las pruebas SQL de RR-9, RR-10, RR-11, RR-19, RR-94, RR-95, RR-96, RR-97, RR-98, RR-99, RR-100 y confirmar RED.
- [ ] Implementar en `database/03_reglas/evaluaciones-publicacion.sql` hasta GREEN y refactorizar.
- [ ] Otorgar privilegios a `rol_visitante` en `database/04_seguridad/evaluaciones-publicacion.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/evaluaciones-publicacion.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-22 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V06 (Recorrido en curso, historial y evaluar) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-22.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Registro de implementación estructural

Cuatro tablas y seis FK verificadas. RR-9/10/11 NOT NULL, RR-94 CHECK. Triggers de RR-19/95–100; regresión con recorridos completos, abandonados y en curso, ruta distinta, fechas, marca, duplicados por objetivo, y cambios de recorrido y TRANSITA. Se preserva el respaldo cuando se modifican RECORRIDO, SOBRE o TRANSITA. No se declaran cubiertos todos los escenarios ni concurrencia. Pendientes integración de visitantes reales, rutinas y privilegios.

Evidencia compartida del PR #23: RED estructural `26b5dd7` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46432072128)), GREEN estructural `bc8085e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46432318768)); RED de participación `60b0fb5` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46433062867)) y GREEN `f7f542e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46433348429)).

Auditoría del contrato físico completo (30 relaciones y 33 FK disponibles) y regresiones de integración: RED `b01955e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46454917910)), que detectó RR-85 al eliminar CONECTA; GREEN `26f2eab` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46455184644)). La auditoría falló inicialmente por sintaxis de la prueba, corregida antes de observar RED. Los identificadores de actor de los fixtures son temporales, se revierten y se reemplazarán al integrar los actores reales.
