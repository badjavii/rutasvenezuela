# Tareas: reportes promociones

RP-2 se verificó en local el 5 de diciembre de 2026.

## T-01. Capa de datos

- [x] Consultar experiencia_turistica, promueve, dirige, ampara y credencial_digital. La identidad y la vigencia se obtienen de las rutinas de promociones y credenciales.
- [x] Escribir las pruebas SQL de los criterios y confirmar RED.
- [x] Implementar en `database/03_reglas/reportes-promociones.sql` hasta GREEN y refactorizar.
- [x] Otorgar privilegios a `rol_guia`, `rol_comercio` en `database/04_seguridad/reportes-promociones.sql`.
- [x] Cargar datos de prueba en `database/05_datos/reportes-promociones.sql`.

## T-02. Capa de aplicación

- [x] Conectar la consulta de solo lectura al repositorio mediante la sesión verificada y `withActor`.
- [x] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [x] Construir V20 (RP-2 Experiencias y credenciales) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [x] Ejecutar los casos de aceptación de RP-2.
- [x] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.


## Pruebas locales

PostgreSQL separa las ediciones con el mismo título, reconoce credenciales vencidas, cuenta los beneficiarios canjeados y excluye los pagos cancelados. La cuenta de otro comercio y la de otro guía con el mismo RTN y diferente licencia reciben su propio resultado vacío. La prueba se ejecutó también con el esquema sin datos de demostración.

En Chrome se verificaron el acceso del comercio y del guía, la denegación al visitante, las dos páginas de resultados, la búsqueda sin coincidencias y el orden por importe. Las 206 pruebas unitarias y la compilación de producción pasaron.
