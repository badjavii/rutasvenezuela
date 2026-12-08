# Tareas: instituciones entes

El estado de implementación se registra solo aquí. Existe evidencia parcial de la fase estructural; consultar el registro al final.

## T-01. Capa de datos

- [x] Crear `ente_publico`, `cuenta_ente_publico`, `competencia` en `database/01_tablas/instituciones-entes.sql`.
- [x] Agregar las 3 claves foráneas hacia destinos disponibles.
- [x] Integrar la FK a CUENTA en el PR #25.
- [ ] Completar cobertura individual de RR-4, RR-12, RR-16, RR-17, RR-82.
- [x] Escribir pruebas de operaciones HU-31 y observar RED/GREEN.
- [x] Implementar rutinas CRUD en `database/03_reglas/instituciones-entes.sql` hasta GREEN.
- [x] Otorgar privilegios a `rol_administrador` en `database/04_seguridad/instituciones-entes.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/instituciones-entes.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-31.1, HU-31.2, HU-31.3, HU-31.4 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V18 (Actores) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-31.1, HU-31.2, HU-31.3, HU-31.4.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Registro de implementación estructural

Tres tablas creadas y tres FK verificadas. Falta exclusivamente la FK propia de CUENTA_ENTE_PUBLICO a CUENTA, que aún no existe. RR-4/12/82 simples, RR-16/17/82 diferidas; se comprobaron participación obligatoria, unicidad y rechazo de competencia municipal múltiple. Pendientes integración de cuentas válidas, concurrencia, rutinas y privilegios.

Evidencia compartida del PR #23: RED estructural `26b5dd7` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46432072128)), GREEN estructural `bc8085e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46432318768)); RED de participación `60b0fb5` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46433062867)) y GREEN `f7f542e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46433348429)).

Auditoría del contrato físico completo (30 relaciones y 33 FK disponibles) y regresiones de integración: RED `b01955e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46454917910)), que detectó RR-85 al eliminar CONECTA; GREEN `26f2eab` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46455184644)). La auditoría falló inicialmente por sintaxis de la prueba, corregida antes de observar RED. Los identificadores de actor de los fixtures son temporales, se revierten y se reemplazarán al integrar los actores reales.

## Avance del PR #25

Cuarta FK `fk_cuenta_ente_publico_cuenta` incorporada, con cuentas reales en los fixtures. Prueba RR-16 bajo dos sesiones READ COMMITTED verificada en `631dacc` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46461060540)): dos borrados concurrentes no eliminan la última competencia. Pendientes las rutinas, permisos y aceptación.

## Rutinas protegidas (PR #32)

RED `bc6dbb8` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46893024825)): procedimiento de registro inexistente. GREEN `737613a` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46893148049)): construcción repetible, pruebas SQL y concurrencia. Tres procedimientos de escritura y dos funciones de consulta; cuenta y competencias se crean/modifican/eliminan en la misma transacción, contraseña bcrypt mediante pgcrypto (coste 10, máximo 72 bytes, NULL al modificar conserva el hash). Consultas no exponen el hash. Se comprueba el rol y la identidad del administrador; se conservan restricciones y FK. JSONB transporta solo las claves de los municipios y no agrega atributos al modelo. Coordinar el contrato de hash y autenticación con Valeria; seeds, cobertura individual restante, backend y UI pendientes.

## Muestra V18 instituciones (PR #45)

Pestaña propia de HU-31 con tabla, formulario lateral, selección de municipios mediante MultiPicker, error de RIF/denominación repetidos, RR-16/RR-82 y eliminación bloqueada. Datos ficticios, sin guardar credenciales. No modifica las pestañas de otros responsables. Aceptación de UI-V18 y conexión real pendientes.
