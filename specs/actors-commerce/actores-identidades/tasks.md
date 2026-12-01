# Tareas: actores identidades

El estado de implementación se registra solo aquí. Existe evidencia estructural en el PR #25; no se declara completada la capacidad.

## T-01. Capa de datos

- [x] Crear `cuenta`, `visitante`, `cuenta_visitante`, `funcionario`, `cuenta_funcionario`, `pertenece_a`, `administrador`, `cuenta_administrador` en `database/01_tablas/actores-identidades.sql`.
- [x] Agregar sus claves foráneas en `database/02_claves/actores-identidades.sql`.
- [ ] Escribir las pruebas SQL de RR-46, RR-49, RR-50, RR-51, RR-61, RR-62, RR-64, RR-65, RR-68, RR-120 y confirmar RED.
- [ ] Implementar en `database/03_reglas/actores-identidades.sql` hasta GREEN y refactorizar.
- [ ] Otorgar privilegios a `rol_visitante`, `rol_guia`, `rol_comercio`, `rol_ente`, `rol_funcionario`, `rol_administrador` en `database/04_seguridad/actores-identidades.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/actores-identidades.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-09.1, HU-09.2, HU-09.3, HU-09.4, HU-26.1, HU-26.2, HU-26.3, HU-26.4, HU-08 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V18 (Actores), V01 (Iniciar sesión) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-09.1, HU-09.2, HU-09.3, HU-09.4, HU-26.1, HU-26.2, HU-26.3, HU-26.4, HU-08.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Registro del PR #25

Implementación adelantada por Javier sobre el módulo cuya responsabilidad académica corresponde a Valeria: ocho tablas y ocho FK propias; RR-46/49/50/51/120 declarativas y RR-61/62/64/65/68 mediante verificaciones diferidas. RR-61 comprueba las cinco asociaciones existentes; falta instalar el trigger en CUENTA_COMERCIO cuando se cree, y la FK de CUENTA_GUIA hacia CUENTA corresponde a movilidad. La aceptación de la capacidad, autenticación, permisos y datos persistentes siguen pendientes. Se requiere revisión de Valeria.

RED `dec3e60` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46459993634)): falta CUENTA. GREEN `8956b11` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46460206031)): build y suite SQL completos correctos.
