# Tareas: patrimonio anclajes 3d

El estado de implementación se registra solo aquí. Existe evidencia parcial de la fase estructural; consultar el registro al final.

## T-01. Capa de datos

- [x] Crear `punto_geoespacial`, `punto_hipervinculo`, `recurso_3d`, `proyecta` en `database/01_tablas/patrimonio-anclajes-3d.sql`.
- [x] Agregar sus claves foráneas en `database/02_claves/patrimonio-anclajes-3d.sql`.
- [ ] Escribir las pruebas SQL de RR-3, RR-15, RR-80, RR-81 y confirmar RED.
- [ ] Implementar en `database/03_reglas/patrimonio-anclajes-3d.sql` hasta GREEN y refactorizar.
- [ ] Otorgar privilegios a `rol_visitante`, `rol_administrador` en `database/04_seguridad/patrimonio-anclajes-3d.sql`.
- [x] Escribir datos de demostración en `database/05_datos/patrimonio-anclajes-3d.sql` (recurso local y tres puntos; integración verificada por CI pendiente de confirmar).

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-02, HU-13.1, HU-13.2, HU-13.3, HU-13.4, HU-14.1, HU-14.2, HU-14.3, HU-14.4 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V05 (Realidad aumentada (móvil)), V15 (Realidad aumentada (admin)) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-02, HU-13.1, HU-13.2, HU-13.3, HU-13.4, HU-14.1, HU-14.2, HU-14.3, HU-14.4.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Registro de implementación estructural

Cuatro tablas y cuatro FK verificadas. RR-3/78/80/81 mediante restricciones, RR-15 diferida. Se probaron recurso obligatorio, modificación del identificador, eliminación independiente y límites de coordenadas, orientación, altitud, radio y escala. Se conserva provisionalmente INTEGER sin IDENTITY para id_recurso, en atención a los criterios de identificador editable y duplicado rechazado; ratificar tipo con el equipo. Pendientes concurrencia, rutinas y búsqueda trigonométrica.

Evidencia compartida del PR #23: RED estructural `26b5dd7` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46432072128)), GREEN estructural `bc8085e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46432318768)); RED de participación `60b0fb5` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46433062867)) y GREEN `f7f542e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46433348429)).

Auditoría del contrato físico completo (30 relaciones y 33 FK disponibles) y regresiones de integración: RED `b01955e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46454917910)), que detectó RR-85 al eliminar CONECTA; GREEN `26f2eab` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46455184644)). La auditoría falló inicialmente por sintaxis de la prueba, corregida antes de observar RED. Los identificadores de actor de los fixtures son temporales, se revierten y se reemplazarán al integrar los actores reales.

## Administración patrimonial (PR #49)

RED `c6181d1` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/47438222525)): rutina de categorías inexistente. GREEN `7af2f00` ([CI SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/47438430109)): operaciones administrativas, permisos y regresiones. No equivale a aceptación de todas las HU ni a conexión UI. 9 operaciones: 6 procedimientos, 3 funciones. HU-02 (proximidad 3D) pendiente de referencia vertical; no se usa la elevación del hito como altitud del suelo. Falta cobertura individual y conexión UI.

## HU-02 / V05 (PR #54)

- [x] Prueba SQL de proximidad, radios, retorno de recurso/enlaces y autorización; RED [CI](https://github.com/badjavii/rutasvenezuela/actions/runs/47448795975), GREEN [CI](https://github.com/badjavii/rutasvenezuela/actions/runs/47448982714).
- [x] Implementar consulta trigonométrica y permisos de visitante sin SELECT directo de tablas.
- [x] Implementar Repository y visor de desarrollo con cámara y malla glTF local; pruebas unitarias escritas.
- [ ] Ratificar referencia vertical y radio efectivo con equipo/docente.
- [ ] Conectar posición y consulta real a sesión autenticada, comprobar compatibilidad de cámara y realizar aceptación en dispositivo móvil. No declarar AR espacial completo.
