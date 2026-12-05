# Tareas: credenciales gestion

El avance de esta rama corresponde a la capa de datos de V08 y V10.

## T-01. Capa de datos

- [x] Crear `credencial_digital`, `adquiere`, `ampara`, `reserva_hito`, `reserva_comercio`, `valida` en `database/01_tablas/credenciales-gestion.sql`.
- [x] Agregar sus claves foráneas en `database/02_claves/credenciales-gestion.sql`.
- [ ] Escribir las pruebas SQL de RR-55, RR-56, RR-57, RR-58, RR-59, RR-72, RR-73, RR-127, RR-128, RR-129, RR-130, RR-131, RR-132, RR-133, RR-134 y confirmar RED.
- [ ] Implementar en `database/03_reglas/credenciales-gestion.sql` hasta GREEN y refactorizar.
- [x] Otorgar privilegios a `rol_visitante`, `rol_guia`, `rol_comercio` en `database/04_seguridad/credenciales-gestion.sql`.
- [x] Cargar una reserva de demostración para el visitante DEMO-S-V1 y el guía RTN-DEMO-001 en `database/05_datos/credenciales-gestion.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-07, HU-23.1, HU-23.2, HU-23.3, HU-27 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V10 (Validar y canjear credencial), V08 (Mis credenciales) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-07, HU-23.1, HU-23.2, HU-23.3, HU-27.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

## Verificación local de V08 y V10

Se probaron las seis relaciones, sus diez claves foráneas y las rutinas de emisión, consulta, cancelación, validación y canje. V08 reserva en horas en punto de Venezuela. V10 comprueba el rol, la cuenta asignada, el estado y el horario vigente antes de canjear.

La prueba inicial falló al faltar la consulta de credenciales. Con los cambios aplicados pasaron dos construcciones consecutivas, la suite SQL y la regresión de concurrencia del repositorio. También se comprobó la reserva vinculada a una promoción y el rechazo de una cuenta de guía presentada con rol de comercio.

Base local de develop 846a967. Para reproducir la integración se necesitan las cinco funciones de identidad del #46 (1e18e74) y las relaciones y datos de prueba de promociones del #47 (6ec3e08). Los accesos de V08 y V10 usan las funciones de identidad de esos módulos. Probar la aplicación web requiere además la sesión de V01.

## Integración local del 5 de diciembre

Sobre develop b1f50c9 y el esquema de promociones del PR #47 (6ec3e08), PostgreSQL construyó 84 tablas académicas y la tabla técnica sesion_web. Las seis relaciones de credenciales tienen seis claves primarias y diez claves foráneas. Pasaron la construcción repetida con los datos de defensa, la construcción sin datos y la suite SQL en ambos modos.
