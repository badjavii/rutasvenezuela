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

## Datos de defensa y prueba entre V08, V10 y V20

La carga incluye cuatro actividades en Catedral con tres ediciones cada una, además de la visita original. Los 36 registros adicionales combinan grupos de uno a tres beneficiarios, reservas de hito o comercio y distintos estados. Hay 13 ediciones y 37 credenciales en total. La prueba de datos confirma ocho canjes, doce cancelaciones y Bs. 810 abonados en las doce ediciones adicionales.

En una instalación temporal con las pantallas de #76, el inicio de sesión de #77 y el reporte de #84, un visitante reservó dos credenciales para la misma experiencia, por Bs. 20 y Bs. 30. Se adelantó la hora de las citas en la base de ensayo para probar el canje. Después del canje por el guía y el comercio, V20 mostró dos canjeadas, cinco beneficiarios y el mismo importe. Dos sesiones del guía intentaron canjear el mismo código y solo una lo consiguió.

## Ensayo de integración del 5 de diciembre

Se reunieron los PR de Valeria sobre `develop` en `02d977f`, que incluye el reporte de afluencia de Sebastián. Se comprobó la integración en el orden #75, #76, #77, #78, #79, #80, #82, #83 y #84. Pasaron 242 pruebas unitarias, ESLint, la compilación de producción con Webpack y la suite de PostgreSQL con datos y sin ellos.

| Vista | Comprobación local |
|---|---|
| V01, V08 y V10 | Inicio de sesión del guía con RTN y licencia, reserva por el visitante, canje por el aliado asignado y un único canje ante dos solicitudes simultáneas. |
| V04 y V11 | Navegación con las pestañas compartidas de la ruta. El alta, la edición y la retirada de la experiencia se reflejaron en las promociones del visitante. |
| V18 | Se probaron en Chrome el registro, la consulta, la edición y la eliminación de visitantes, funcionarios y comercios. Con los datos de demostración se abrió la segunda página de los tres listados (12 visitantes, 11 funcionarios y 11 comercios). |
| V20 | El reporte del comercio y del guía reflejó los canjes, los beneficiarios y el importe abonado. Se comprobó el aislamiento entre cuentas. |

La matriz de aceptación del proyecto conserva los casos planificados. Aquí se registran los recorridos ejecutados en el ensayo local.
