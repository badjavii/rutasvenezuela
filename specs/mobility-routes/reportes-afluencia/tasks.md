# Tareas: reportes afluencia

El estado de implementación se registra solo aquí. La consulta de la capa de datos tiene RED `61c0870` y GREEN `5c00f76`, en `database/tests/reportes-afluencia-rutinas.sql`.

## T-01. Capa de datos

- [x] Identificar las tablas de otras capacidades que se leen (sección 8 de la spec).
- [x] Escribir las pruebas SQL de los criterios y confirmar RED (`61c0870`): conteos con un recorrido en curso, promedios de dos evaluaciones del mismo visitante, hito más visitado con empate, rango de fechas, filtros, competencia, ruta privada y cuentas que no corresponden al rol.
- [x] Implementar en `database/03_reglas/reportes-afluencia.sql` hasta GREEN y refactorizar (`5c00f76`): `fn_reporte_afluencia`.
- [x] Otorgar privilegios a `rol_ente`, `rol_funcionario` en `database/04_seguridad/reportes-afluencia.sql` (`5c00f76`). La prueba exige que solo esos dos roles la ejecuten.
- [x] Cargar datos de prueba en `database/05_datos/reportes-afluencia.sql`: no hace falta un archivo propio; la demostración usa los recorridos de `rutas-recorridos.sql`, las evaluaciones y las competencias de Javier (RED `256857a`, GREEN `c955fb1`; contrato en `database/tests/datos-movilidad-rutas.sql`).

## T-02. Capa de aplicación

- [x] Agregar `fn_competencia_afluencia` para la denominación y la competencia de la institución (RED y GREEN en `database/tests/reportes-afluencia-rutinas.sql`; decisión pendiente de confirmar, sección 8).
- [x] RP-3 no tiene acciones: `web/server/repositories/route-flow.ts` consulta la competencia y el reporte con la sesión del ente o del funcionario, con pruebas unitarias.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [x] Construir V21 (RP-3 Afluencia y calidad por ruta) en `/reportes/afluencia-por-ruta` con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv). Verificado de punta a punta contra el gestor local el 05/12/2026: el ente y su funcionario ven lo mismo, otro ente ve solo su competencia, rango por defecto de 90 días, rango invertido, filtro fuera de la competencia y visitante sin permiso.

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de RP-3.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.
