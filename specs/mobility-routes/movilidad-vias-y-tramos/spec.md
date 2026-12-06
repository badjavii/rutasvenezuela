# Especificación: movilidad vias y tramos

**Identificador SDD:** `SDD-MR-03`

## 1. Objetivo

Describir el comportamiento verificable de movilidad vias y tramos: 8 historias de Sebastián Armas (HU-15.1, HU-15.2, HU-15.3, HU-15.4, HU-35.1, HU-35.2, HU-35.3, HU-35.4), conforme a la primera entrega.

## 2. Requisitos funcionales

- Registrar vía: «Como administrador quiero registrar vías, para tener la red física sobre la que pasan las rutas.».
- Consultar vía: «Como administrador quiero consultar las vías registradas, para revisar la red física y su estado.».
- Modificar vía: «Como administrador quiero modificar los datos y el estado de una vía, para mantener la red al día.».
- Eliminar vía: «Como administrador quiero eliminar vías, para quitar las que se cargaron por error.».
- Registrar tramo: «Como administrador quiero registrar los tramos de cada vía y cómo se conectan entre sí, para poder calcular desplazamientos y desvíos.».
- Consultar tramo: «Como administrador quiero consultar los tramos de una vía y sus conexiones, para revisar la topología de la red.».
- Modificar tramo: «Como administrador quiero modificar un tramo y sus conexiones, para mantener la topología al día.».
- Eliminar tramo: «Como administrador quiero eliminar tramos, para quitar los que se cargaron por error.».

## 3. Reglas de negocio

RR del capítulo 7 de la primera entrega escritas sobre las tablas de esta capacidad (la relación del ∀ exterior), con su autor. La fórmula completa está en el informe y el texto en el [catálogo RR](../../../docs/requirements/relational-rules.md). No se modifican las restricciones del modelo relacional validado.

- RR-29 (VIA, Sebastián): Toda vía tiene al menos un tramo.
- RR-30 (VIA, Sebastián): Toda vía tiene al menos un modo permitido.
- RR-102 (VIA, Sebastián): El tipo de vía es calle, avenida, bulevar, caminería, sendero, puente u otro, y su estado es habilitada o cierre total por mantenimiento. Cada modo permitido es a pie, bicicleta, transporte público o vehículo adaptado.
- RR-103 (CONECTA, Sebastián): Un tramo no se conecta consigo mismo.

## 4. Criterios de aceptación

### Registrar vía

- Criterio 1: Cada vía tiene nombre, tipo (calle, avenida, bulevar, caminería, sendero, puente u otro), modos de recorrido permitidos (a pie, bicicleta, transporte público o vehículo adaptado) y condiciones del terreno.
  - Dado: El administrador inició sesión con su rol.
  - Cuando: El administrador solicita registrar vías.
  - Entonces: Cada vía tiene nombre, tipo (calle, avenida, bulevar, caminería, sendero, puente u otro), modos de recorrido permitidos (a pie, bicicleta, transporte público o vehículo adaptado) y condiciones del terreno.
- Criterio 2: La vía se ubica en un municipio y un estado.
  - Dado: El administrador inició sesión con su rol.
  - Cuando: El administrador solicita registrar vías.
  - Entonces: La vía se ubica en un municipio y un estado.
- Criterio 3: Si registro una vía con el mismo nombre en el mismo municipio y estado que otra, el sistema la rechaza.
  - Dado: El administrador inició sesión con su rol.
  - Cuando: El administrador registra una vía con el mismo nombre en el mismo municipio y estado que otra.
  - Entonces: El sistema la rechaza.
- Criterio 4: La vía tiene un estado que indica si está habilitada o tiene cierre total por mantenimiento.
  - Dado: El administrador inició sesión con su rol.
  - Cuando: El administrador solicita registrar vías.
  - Entonces: La vía tiene un estado que indica si está habilitada o tiene cierre total por mantenimiento.

### Consultar vía

- Criterio 1: Puedo ver las vías de un municipio con su estado.
  - Dado: El administrador inició sesión con su rol; existe al menos un registro de vía.
  - Cuando: El administrador solicita consultar las vías registradas.
  - Entonces: Puedo ver las vías de un municipio con su estado.
- Criterio 2: Puedo abrir una vía y ver su tipo, sus modos de recorrido permitidos y las condiciones del terreno.
  - Dado: El administrador inició sesión con su rol; existe al menos un registro de vía.
  - Cuando: El administrador solicita consultar las vías registradas.
  - Entonces: Puedo abrir una vía y ver su tipo, sus modos de recorrido permitidos y las condiciones del terreno.

### Modificar vía

- Criterio 1: Puedo cambiar sus datos y su estado (habilitada o con cierre total por mantenimiento).
  - Dado: El administrador inició sesión con su rol; existe la vía que se va a modificar.
  - Cuando: El administrador solicita modificar los datos y el estado de una vía.
  - Entonces: Puedo cambiar sus datos y su estado (habilitada o con cierre total por mantenimiento).
- Criterio 2: Si cambio el nombre, el municipio o el estado y la vía queda con el mismo nombre que otra del mismo municipio y estado, el sistema lo rechaza.
  - Dado: El administrador inició sesión con su rol; existe la vía que se va a modificar.
  - Cuando: El administrador cambia el nombre, el municipio o el estado y la vía queda con el mismo nombre que otra del mismo municipio y estado.
  - Entonces: El sistema lo rechaza.
- Criterio 3: El tipo y los modos de recorrido siguen siendo de los valores permitidos.
  - Dado: El administrador inició sesión con su rol; existe la vía que se va a modificar.
  - Cuando: El administrador solicita modificar los datos y el estado de una vía.
  - Entonces: El tipo y los modos de recorrido siguen siendo de los valores permitidos.

### Eliminar vía

- Criterio 1: Si la vía no tiene paradas asociadas, se elimina junto con sus tramos, siempre que ningún tramo tenga incidencias o hitos.
  - Dado: El administrador inició sesión con su rol; existe la vía que se va a eliminar; la vía no tiene paradas asociadas.
  - Cuando: El administrador solicita eliminar vías.
  - Entonces: Se elimina junto con sus tramos, siempre que ningún tramo tenga incidencias o hitos.
- Criterio 2: Si la vía tiene paradas asociadas, el sistema no la elimina.
  - Dado: El administrador inició sesión con su rol; existe la vía que se va a eliminar; la vía tiene paradas asociadas.
  - Cuando: El administrador solicita eliminar vías.
  - Entonces: El sistema no la elimina.

### Registrar tramo

- Criterio 1: Cada tramo pertenece a una vía, y una vía tiene uno o más tramos.
  - Dado: El administrador inició sesión con su rol.
  - Cuando: El administrador solicita registrar los tramos de cada vía y cómo se conectan entre sí.
  - Entonces: Cada tramo pertenece a una vía, y una vía tiene uno o más tramos.
- Criterio 2: Para cada tramo se registra si tiene desniveles o escalinatas.
  - Dado: El administrador inició sesión con su rol.
  - Cuando: El administrador solicita registrar los tramos de cada vía y cómo se conectan entre sí.
  - Entonces: Para cada tramo se registra si tiene desniveles o escalinatas.
- Criterio 3: Se registra con qué otros tramos se conecta, también de vías distintas.
  - Dado: El administrador inició sesión con su rol.
  - Cuando: El administrador solicita registrar los tramos de cada vía y cómo se conectan entre sí.
  - Entonces: Se registra con qué otros tramos se conecta, también de vías distintas.
- Criterio 4: Un tramo no se puede conectar consigo mismo.
  - Dado: El administrador inició sesión con su rol.
  - Cuando: El administrador solicita registrar los tramos de cada vía y cómo se conectan entre sí.
  - Entonces: Un tramo no se puede conectar consigo mismo.

### Consultar tramo

- Criterio 1: Puedo ver los tramos de una vía y sus conexiones.
  - Dado: El administrador inició sesión con su rol; existe al menos un registro de tramo.
  - Cuando: El administrador solicita consultar los tramos de una vía y sus conexiones.
  - Entonces: Puedo ver los tramos de una vía y sus conexiones.

### Modificar tramo

- Criterio 1: Puedo cambiar los datos del tramo: si tiene desniveles o escalinatas.
  - Dado: El administrador inició sesión con su rol; existe el tramo que se va a modificar.
  - Cuando: El administrador solicita modificar un tramo y sus conexiones.
  - Entonces: Puedo cambiar los datos del tramo: si tiene desniveles o escalinatas.
- Criterio 2: Puedo agregar o quitar conexiones con otros tramos.
  - Dado: El administrador inició sesión con su rol; existe el tramo que se va a modificar.
  - Cuando: El administrador solicita modificar un tramo y sus conexiones.
  - Entonces: Puedo agregar o quitar conexiones con otros tramos.
- Criterio 3: Un tramo no se puede conectar consigo mismo.
  - Dado: El administrador inició sesión con su rol; existe el tramo que se va a modificar.
  - Cuando: El administrador solicita modificar un tramo y sus conexiones.
  - Entonces: Un tramo no se puede conectar consigo mismo.

### Eliminar tramo

- Criterio 1: Si el tramo no tiene incidencias, paradas ni hitos, se elimina.
  - Dado: El administrador inició sesión con su rol; existe el tramo que se va a eliminar; el tramo no tiene incidencias, paradas ni hitos.
  - Cuando: El administrador solicita eliminar tramos.
  - Entonces: Se elimina.
- Criterio 2: Si tiene incidencias, paradas o hitos, el sistema no lo elimina.
  - Dado: El administrador inició sesión con su rol; existe el tramo que se va a eliminar; el tramo tiene incidencias, paradas o hitos.
  - Cuando: El administrador solicita eliminar tramos.
  - Entonces: El sistema no lo elimina.

## 5. Restricciones técnicas

- Capa de datos: PostgreSQL alojado en Supabase y usado solo como PostgreSQL (sin Supabase Auth ni su API automática). La profesora aprobó RLS selectivo de PostgreSQL para las consultas (30/11/2026): su diseño está en el [contrato de seguridad](../../../docs/development/security.md). Objetos en el esquema `rutasvzla`. Las reglas de negocio se implementan en el gestor con restricciones, triggers, funciones y procedimientos en PL/pgSQL, y el gestor autoriza cada operación con roles y `GRANT`/`REVOKE`.
- Capa de aplicación: Next.js en el servidor (server actions y `server/db`). Abre la transacción, ejecuta `SET LOCAL ROLE` con el rol de la sesión y llama a la función o al procedimiento. No repite las reglas del gestor ni decide permisos por su cuenta.
- Capa de presentación: Next.js (server components y client components). Muestra los datos y los errores que devuelve el gestor; sus validaciones son solo de experiencia de usuario.
- Tablas propias: `via`, `via_modo`, `tramo`, `conecta`. Nombres físicos según las [convenciones de base de datos](../../../docs/development/database-conventions.md).
- Claves foráneas hacia tablas de otras capacidades (se crean en `database/02_claves/`, después de todas las tablas):
  - `municipio` (MUNICIPIO), de `territorio-catalogo` (Javier).
- Roles que actúan: `rol_administrador`.

## 6. Fuera de alcance

Cambiar el modelo relacional o agregar reglas sin fuente. Crear o alterar tablas de otras capacidades: solo se referencian o se leen, y cualquier cambio se coordina con su responsable.

## 7. Decisiones abiertas

- Al escribir la prueba SQL de cada historia, indicar qué RR de la sección 3 cubre.
- Acordar con Javier los datos de prueba de las tablas referidas.

## 8. Decisiones de implementación

Aprobadas por Sebastián Armas el 27/11/2026, junto con la especificación. No agregan reglas: aplican las RR, los criterios y las [convenciones de base de datos](../../../docs/development/database-conventions.md) a casos que el informe no detalla.

- Claves foráneas: `tramo` → `via` y `via_modo` → `via` con `ON DELETE CASCADE` (HU-15.4, criterio 1: la vía se elimina junto con sus tramos); `conecta` → `tramo`, origen y destino, con `ON DELETE CASCADE` (HU-35.4, criterio 1: solo bloquean incidencias, paradas o hitos). Las referencias entrantes `esta_en`, `afecta_tramo` y `se_ubica_en` → `tramo` usan `ON DELETE RESTRICT`, que es lo que cumple HU-15.4 y HU-35.4, criterio 2.
- RR-29 y RR-30 se verifican al confirmar la transacción, con un trigger de restricción diferido. Registrar una vía incluye sus modos y al menos un tramo en la misma operación. No se puede eliminar el último tramo de una vía ni quitarle su último modo.
- `numero_tramo` lo asigna la rutina: el siguiente número dentro de la vía, empezando en 1.
- `conecta` guarda cada conexión una sola vez y se lee en los dos sentidos, como la RR-85. La rutina no inserta (B, A) si ya existe (A, B).
- Los `CHECK` de la RR-102 usan los textos exactos del capítulo 7, con tildes (`'caminería'`, `'transporte público'`, `'vehículo adaptado'`…).
- Integración: cambiar el municipio de una vía con un hito en alguno de sus tramos lo rechaza la RR-79 (`patrimonio-hitos`, Javier).
- Rutinas (aprobadas por Sebastián Armas el 02/12/2026): `sp_registrar_via` recibe los modos y los datos de cada tramo; `sp_modificar_via` recibe la lista completa de modos y quita los que faltan; las conexiones se agregan y se quitan con `sp_conectar_tramos` y `sp_desconectar_tramos`. Los rechazos de las claves y las reglas se devuelven con un mensaje para la interfaz, con el mismo código de error y la misma restricción.
- Vías y tramos en V16 (05/12/2026, decidido en sesión autónoma; pendiente de confirmar por Sebastián Armas): `fn_consultar_vias` acepta estado y municipio nulos para listar todas las vías, y devuelve además el estado, el municipio y cuántas paradas tiene cada vía (`esta_en`). Son las columnas de la vista V16 aprobada; la vista no ofrece eliminar una vía con paradas (HU-15.4, criterio 2). El formulario aprobado de V16 no pide tramos, así que registrar una vía desde la web crea su primer tramo sin escalinata ni desnivel, que exige RR-29; el administrador lo ajusta en «Tramos y conexiones». Al guardar un tramo, la aplicación lee sus conexiones y llama a `sp_conectar_tramos` o `sp_desconectar_tramos` solo para las que cambian, en la misma transacción que `sp_modificar_tramo`.
