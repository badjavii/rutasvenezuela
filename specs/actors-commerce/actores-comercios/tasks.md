# Tareas: actores comercios

Las cuatro historias de HU-30 se verificaron en local el 5 de diciembre de 2026.

## T-01. Capa de datos

- [x] Crear `comercio`, `cuenta_comercio`, `ubicado`, `disponible` en `database/01_tablas/actores-comercios.sql`.
- [x] Agregar sus claves foráneas en `database/02_claves/actores-comercios.sql`.
- [x] Escribir las pruebas SQL de RR-47, RR-48, RR-60, RR-63, RR-66, RR-67, RR-119, RR-121 y confirmar RED.
- [x] Implementar en `database/03_reglas/actores-comercios.sql` hasta GREEN y refactorizar.
- [x] Otorgar privilegios a `rol_administrador` en `database/04_seguridad/comercios-administracion.sql`.
- [x] Reutilizar los tres comercios de defensa que carga `database/05_datos/demo-dependencias-sebastian.sql`.

## T-02. Capa de aplicación

- [x] Escribir las server actions de HU-30.1, HU-30.2, HU-30.3, HU-30.4 con `SET LOCAL ROLE`.
- [x] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [x] Construir V18 (Actores) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [x] Ejecutar los casos de aceptación de HU-30.1, HU-30.2, HU-30.3, HU-30.4.
- [x] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.


## Verificación local del 05/12/2026

La suite de PostgreSQL pasó dos veces con los datos de demostración y una vez sin ellos. La prueba de HU-30 cubre los duplicados, el cambio de RIF, la precisión del horario y la ubicación, los permisos y los vínculos que impiden borrar. Dos conexiones simultáneas comprobaron ambos órdenes posibles entre reservar y cambiar un horario.

En Chrome se comprobó el recorrido desde Actores, incluido el rechazo de horarios solapados, la búsqueda, el acceso con el nuevo RIF y el cierre del acceso tras el borrado. Pasaron 199 pruebas unitarias, el análisis de los archivos web modificados y la compilación de producción.
La carga de V18 incorpora ocho comercios, ocho visitantes y diez funcionarios ficticios adicionales. La prueba datos-actores-v18.sql verifica que cada listado tenga una segunda página con cuentas y asociaciones válidas.
