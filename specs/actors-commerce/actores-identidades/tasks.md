# Tareas: actores identidades

El estado de implementación se registra solo aquí. La implementación adelantada en PR #25 se retira para respetar la responsabilidad académica de Valeria.

## T-01. Capa de datos

- [x] Crear `cuenta`, `visitante`, `cuenta_visitante`, `funcionario`, `cuenta_funcionario`, `pertenece_a`, `administrador`, `cuenta_administrador` en `database/01_tablas/actores-identidades.sql`.
- [x] Agregar sus claves foráneas en `database/02_claves/actores-identidades.sql`.
- [ ] Escribir las pruebas SQL de RR-46, RR-49, RR-50, RR-51, RR-61, RR-62, RR-64, RR-65, RR-68, RR-120 y confirmar RED.
- [ ] Implementar en `database/03_reglas/actores-identidades.sql` hasta GREEN y refactorizar.
- [ ] Otorgar privilegios a `rol_visitante`, `rol_guia`, `rol_comercio`, `rol_ente`, `rol_funcionario`, `rol_administrador` en `database/04_seguridad/actores-identidades.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/actores-identidades.sql`.

## T-02. Capa de aplicación

- [x] HU-08 (Sebastián Armas, por decisión del equipo): `fn_iniciar_sesion`, `fn_validar_sesion` y `sp_cerrar_sesion` (RED `0405d4a`, GREEN `1c7aed2`, `database/tests/inicio-sesion.sql`); acciones de entrar y salir y `getVerifiedSession` (RED `c8bac22` y `7e86859`, GREEN `3f1745d`).
- [ ] Escribir las server actions de HU-09.1, HU-09.2, HU-09.3, HU-09.4, HU-26.1, HU-26.2, HU-26.3, HU-26.4, HU-08 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [x] Construir V01 (Iniciar sesión) en `/entrar`, con los estados Formulario y Datos incorrectos (`3f1745d`).
- [ ] Construir V18 (Actores) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-09.1, HU-09.2, HU-09.3, HU-09.4, HU-26.1, HU-26.2, HU-26.3, HU-26.4, HU-08.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.


## Dependencias

Valeria implementa las ocho relaciones, sus FK y RR; el código histórico de PR #25 no acredita su autoría. Mantener firmas y tipos del modelo aprobado. El build integral está bloqueado hasta incorporar su implementación. No eliminar FK ni pruebas de otras capacidades.

## Primer bloque de identidades del issue #34

Se integraron las ocho tablas, las ocho FK y las verificaciones diferidas, incluidas las seis asociaciones de RR-61. Las rutinas internas fn_cuenta_actual() y fn_administrador_actual() se invocan desde rutinas de negocio con privilegios por firma. El caso identidad-transaccional comprueba el contexto, el tipo de actor y los permisos efectivos. Prueba local en PostgreSQL 17.12: dos construcciones consecutivas, suite SQL y concurrencia del repositorio correctas. Pendientes: los demás actores y el inicio de sesión.

### Entrega parcial del #34

La rama reúne 12 de las 24 relaciones solicitadas: ocho de identidades y cuatro de comercios. En una base temporal PostgreSQL 17.12 se verificó la compatibilidad con el PR #32 (c0274da): pasaron las pruebas de territorio, eventos e instituciones con las funciones de identidad de esta rama. Quedan pendientes las doce relaciones de promociones y credenciales, los demás actores y el inicio de sesión. El issue #34 continúa abierto.

### Resolución de identidad de los cinco actores

Se verificaron las cinco funciones internas de visitante, guía, comercio, ente y funcionario en PostgreSQL sobre la base integrada 846a967. Se prueban las claves naturales, los dos campos del guía y el rechazo de un actor incompatible con la cuenta de la transacción. El PR trata la resolución de identidad correspondiente al #34. La autenticación se integra por separado.

### V01 · Acceso del guía

El formulario solicita RTN, código de licencia y contraseña. La suite SQL comprueba que cada licencia abre su propia cuenta incluso si dos cuentas comparten RTN y contraseña. También comprueba el rechazo de licencias ausentes, vacías o asociadas a otro RTN.

### V18 · Administración de visitantes

HU-09.1–09.4. Un administrador con sesión verificada puede registrar, consultar, editar y eliminar visitantes desde Actores. La consulta admite búsquedas por documento, nombre y país, orden por columnas y paginación. Al cambiar el documento se conserva la cuenta y, si hay actividad, el gestor rechaza el borrado. El bloque utiliza las tablas de credenciales del PR #75.

En PostgreSQL se verificaron el cambio de contraseña, las claves posteriores al cambio de documento, los permisos y el rechazo del borrado por actividad. En Chrome se comprobaron el alta, el duplicado, el cambio de documento con acceso posterior, el rechazo de un visitante en V18 y la pérdida de sesión al eliminar su cuenta. Con doce perfiles del mismo filtro se verificaron la segunda página y el orden descendente. Pasaron las 198 pruebas unitarias de la rama y la compilación de producción.

### V18 · Funcionarios (HU-26.1 a HU-26.4)

El administrador puede registrar, buscar, editar y eliminar funcionarios desde Actores. Al cambiar la cédula o la institución se conserva la cuenta. Se respetan las verificaciones, los cierres y las incidencias creadas por el funcionario. Un traslado que dejaría un cierre sin competencia territorial se rechaza.

En Chrome se probaron el alta, el rechazo del duplicado, el filtro por institución, su conservación al ordenar y paginar, el acceso tras el traslado, el borrado y la pérdida de acceso al eliminar la cuenta. Las pruebas SQL cubren la conservación de la adscripción tras un traslado rechazado y la invalidez de la sesión tras eliminar el funcionario. Pasaron 198 pruebas unitarias, la comprobación de tipos, ESLint y la compilación de producción.
