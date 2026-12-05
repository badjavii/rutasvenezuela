# Tareas: promociones experiencias

El estado de implementación se registra solo aquí. No existen pruebas ejecutadas de esta capacidad.

## T-01. Capa de datos

- [ ] Crear `experiencia_turistica`, `promueve`, `dirige`, `transcurre`, `incluye`, `incluye_comercio` en `database/01_tablas/promociones-experiencias.sql`.
- [ ] Agregar sus claves foráneas en `database/02_claves/promociones-experiencias.sql`.
- [ ] Escribir las pruebas SQL de RR-52, RR-53, RR-54, RR-69, RR-70, RR-71, RR-122, RR-123, RR-124, RR-125, RR-126 y confirmar RED.
- [ ] Implementar en `database/03_reglas/promociones-experiencias.sql` hasta GREEN y refactorizar.
- [ ] Otorgar privilegios a `rol_visitante`, `rol_guia`, `rol_comercio` en `database/04_seguridad/promociones-experiencias.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/promociones-experiencias.sql`.

## T-02. Capa de aplicación

- [ ] Escribir las server actions de HU-32, HU-18.1, HU-18.2, HU-18.3, HU-18.4 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [ ] Construir V04 (Detalle de ruta), V11 (Mis experiencias) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-32, HU-18.1, HU-18.2, HU-18.3, HU-18.4.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

### Entrega parcial del #34 · Estructura e integridad

Las seis relaciones de experiencias y sus claves foráneas están implementadas. Las pruebas cubren el promotor, el guía y la ruta obligatorios, los destinos incluidos, la visibilidad de la ruta y los límites de fechas, precios, descuentos y cupo. Se ejecutaron la construcción y la suite SQL de PostgreSQL sobre `develop` (846a967). Las rutinas de consulta y gestión y sus pantallas se integrarán por separado.

## Rutinas de consulta y gestión · verificación local

V04 consulta por la clave completa de una ruta y usa la fecha de Venezuela para ambos extremos de la vigencia. V11 permite al comercio promotor y al guía responsable registrar, consultar, modificar y retirar sus experiencias. Se conserva toda reserva al editar la clave y se impide reducir el cupo o la vigencia por debajo de lo ya reservado.

Base local de develop 846a967. Se integraron las revisiones del #46 y el #47 y la rama de datos de credenciales 6c642e0 en una rama de ensayo. La prueba inicial falló al faltar la función de consulta. Después pasaron dos construcciones consecutivas, las pruebas de HU-18 y HU-32, la suite SQL y la regresión de concurrencia. Se probaron el día de activación y el de vencimiento desde sesiones con husos diferentes al de Venezuela.

El 5 de diciembre se integraron las rutinas con la base del PR #75, que incluye el esquema del #47. Pasó la suite SQL tras dos construcciones consecutivas con datos de demostración y una sin ellos. Las pruebas de vigencia de V04 modifican únicamente la experiencia del escenario. En V11 se verificaron la edición por el guía o comercio responsable y la conservación de una reserva al editar una experiencia.
