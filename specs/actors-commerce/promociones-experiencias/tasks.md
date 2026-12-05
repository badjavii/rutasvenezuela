# Tareas: promociones experiencias

El estado de implementación se registra solo aquí. La verificación de V04 y V11 se registra abajo.

## T-01. Capa de datos

- [ ] Crear `experiencia_turistica`, `promueve`, `dirige`, `transcurre`, `incluye`, `incluye_comercio` en `database/01_tablas/promociones-experiencias.sql`.
- [ ] Agregar sus claves foráneas en `database/02_claves/promociones-experiencias.sql`.
- [ ] Escribir las pruebas SQL de RR-52, RR-53, RR-54, RR-69, RR-70, RR-71, RR-122, RR-123, RR-124, RR-125, RR-126 y confirmar RED.
- [ ] Implementar en `database/03_reglas/promociones-experiencias.sql` hasta GREEN y refactorizar.
- [ ] Otorgar privilegios a `rol_visitante`, `rol_guia`, `rol_comercio` en `database/04_seguridad/promociones-experiencias.sql`.
- [ ] Cargar datos de prueba en `database/05_datos/promociones-experiencias.sql`.

## T-02. Capa de aplicación

- [x] Escribir las server actions de HU-32, HU-18.1, HU-18.2, HU-18.3, HU-18.4 con `SET LOCAL ROLE`.
- [ ] Probar que un rol sin privilegio recibe el rechazo del gestor.

## T-03. Capa de presentación

- [x] Construir V04 (Detalle de ruta), V11 (Mis experiencias) con sus estados de la [matriz de interfaz](../../../docs/testing/interface-cases.csv).

## T-04. Integración y regresión

- [ ] Ejecutar los casos de aceptación de HU-32, HU-18.1, HU-18.2, HU-18.3, HU-18.4.
- [ ] Ejecutar la regresión y actualizar `specs/memory.md` tras verificar.

### Entrega parcial del #34 · Estructura e integridad

Las seis relaciones de experiencias y sus claves foráneas están implementadas. Las pruebas cubren el promotor, el guía y la ruta obligatorios, los destinos incluidos, la visibilidad de la ruta y los límites de fechas, precios, descuentos y cupo. Se ejecutaron la construcción y la suite SQL de PostgreSQL sobre `develop` (846a967). Las rutinas de consulta y gestión y sus pantallas se integrarán por separado.

## Rutinas de consulta y gestión · verificación local

V04 consulta por la clave completa de una ruta y usa la fecha de Venezuela para ambos extremos de la vigencia. V11 permite al comercio promotor y al guía responsable registrar, consultar, modificar y retirar sus experiencias. Se conserva toda reserva al editar la clave y se impide reducir el cupo o la vigencia por debajo de lo ya reservado.

Base local de develop 846a967. Se integraron las revisiones del #46 y el #47 y la rama de datos de credenciales 6c642e0 en una rama de ensayo. La prueba inicial falló al faltar la función de consulta. Después pasaron dos construcciones consecutivas, las pruebas de HU-18 y HU-32, la suite SQL y la regresión de concurrencia. Se probaron el día de activación y el de vencimiento desde sesiones con husos diferentes al de Venezuela.

El 5 de diciembre se integraron las rutinas con la base del PR #75, que incluye el esquema del #47. Pasó la suite SQL tras dos construcciones consecutivas con datos de demostración y una sin ellos. Las pruebas de vigencia de V04 modifican únicamente la experiencia del escenario. En V11 se verificaron la edición por el guía o comercio responsable y la conservación de una reserva al editar una experiencia.

## Pantallas y acciones · verificación local

V04 muestra los datos de las promociones vigentes de la ruta elegida o el estado vacío. Se probó en Chrome el acceso como visitante, la restricción por rol y una ruta con espacios, acentos y el signo de porcentaje. En V11 se probó el registro por el comercio, la edición por el guía, la confirmación de retirada y los mensajes por una credencial ya adquirida.

En la aplicación local con V01, un visitante vio en V04 el alta, el cambio de título y la retirada realizados desde V11 al volver a consultar la ruta. Pasaron la compilación, las 132 pruebas unitarias web y la validación de estilo de estos archivos.

La navegación desde el inicio usa la sesión de V01 y su selector de rutas. La capa de datos requiere las rutinas de promociones y, para gestionar reservas existentes, la capa de credenciales. La publicación se coordina al integrar esas dependencias.

## Integración del 5 de diciembre con V01 y Explorar rutas

Desde V02, el visitante puede abrir las promociones de la ruta elegida y navegar entre Promociones, Seguridad y Valoraciones. V11 y sus operaciones de registro, edición y retirada comprueban la sesión del aliado. Se conserva el diseño de la muestra.

Pasaron las 200 pruebas unitarias de la rama, el control de estilo de los cambios y la compilación de producción. En una copia local con las rutinas de promociones, las credenciales y el acceso del guía por RTN y licencia, pasó la suite de PostgreSQL. Chrome verificó el registro por el comercio, la edición por el guía, el cambio visible en V04, el estado vacío tras retirar la experiencia, la protección de una reserva y el rechazo de visitantes en V11.

## Integración con el detalle de ruta de #81

Prueba manual de HU-32 y HU-06 con un visitante: desde Explorar, abrir una ruta con «Ver ruta», entrar a Promociones, pasar a Valoraciones y regresar a Servicios. En cada pestaña deben conservarse el nombre de la ruta, la secuencia y el botón «Iniciar recorrido».

El 05/12/2026 se reprodujo en Chrome la pérdida de las pestañas y se verificó el recorrido corregido con PostgreSQL. Una URL directa mostró la promoción de demostración de la Ruta histórica de Caracas; una segunda ruta mostró el estado sin promociones. Las dos pestañas respondieron con la página de ruta no encontrada para una clave inexistente y para una ruta privada ajena. Pasaron 210 pruebas unitarias y ESLint. La prueba local de producción usó Webpack con los estilos compilados con Tailwind porque Turbopack no pudo crear su enlace de Windows.

## Listado de V11 (HU-18.2)

La tabla compartida permite buscar por título, ruta o código, filtrar por vigencia y ordenar sus columnas. La consulta limita las filas a diez por página y a la identidad del comercio o guía. En Chrome con PostgreSQL se verificaron la búsqueda combinada, el orden numérico de precios, los límites de página, el acceso de ambos roles y que editar o cerrar el panel conserva el listado de origen.
