# Especificación: rutas recorridos

**Identificador SDD:** `SDD-MR-05`

## 1. Objetivo

Describir el comportamiento verificable de rutas recorridos: 1 historia de Sebastián Armas (HU-21), conforme a la primera entrega.

## 2. Requisitos funcionales

- Registrar recorrido: «Como visitante quiero que se registre cada recorrido que hago de una ruta, para tener mi historial y poder evaluarla.».

## 3. Reglas de negocio

RR del capítulo 7 de la primera entrega escritas sobre las tablas de esta capacidad (la relación del ∀ exterior), con su autor. La fórmula completa está en el informe y el texto en el [catálogo RR](../../../docs/requirements/relational-rules.md). No se modifican las restricciones del modelo relacional validado.

- RR-27 (REALIZA, Sebastián): El visitante de cada recorrido es distinto de null.
- RR-28 (SOBRE, Sebastián): La ruta de cada recorrido es distinta de null.
- RR-44 (RECORRIDO, Sebastián): Todo recorrido lo hace un visitante.
- RR-45 (RECORRIDO, Sebastián): Todo recorrido es sobre una ruta.
- RR-112 (SOBRE, Sebastián): Un recorrido es sobre una ruta fija, una ruta dinámica pública o una ruta dinámica que creó el mismo visitante que hace el recorrido.
- RR-113 (RECORRIDO, Sebastián): Un recorrido en curso no tiene ni fin ni estado; uno terminado tiene los dos. El estado es completado o abandonado, y el fin es posterior al inicio.
- RR-114 (TRANSITA, Sebastián): Los hitos que transita un recorrido están en CONFORMA para la ruta de su fila en SOBRE, y cada paso ocurre entre el inicio y el fin del recorrido.
- RR-115 (SOBRE, Sebastián): Si un recorrido está completado, tiene fila en TRANSITA con cada hito de su ruta.

## 4. Criterios de aceptación

### Registrar recorrido

- Criterio 1: Al iniciar, el sistema crea un recorrido nuevo con su identificador, el visitante, la ruta y la marca de tiempo de inicio.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: Al iniciar.
  - Entonces: El sistema crea un recorrido nuevo con su identificador, el visitante, la ruta y la marca de tiempo de inicio.
- Criterio 2: Solo se pueden recorrer rutas fijas, rutas dinámicas públicas o las rutas propias del visitante.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: El visitante solicita que se registre cada recorrido que hago de una ruta.
  - Entonces: Solo se pueden recorrer rutas fijas, rutas dinámicas públicas o las rutas propias del visitante.
- Criterio 3: Durante el recorrido se registran los hitos por los que el visitante pasa, cada uno con su fecha y hora.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: El visitante solicita que se registre cada recorrido que hago de una ruta.
  - Entonces: Durante el recorrido se registran los hitos por los que el visitante pasa, cada uno con su fecha y hora.
- Criterio 4: Al terminar se guarda la marca de tiempo de fin, que debe ser posterior a la de inicio, y el estado: completado o abandonado.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: Al terminar.
  - Entonces: Se guarda la marca de tiempo de fin, que debe ser posterior a la de inicio, y el estado: completado o abandonado.
- Criterio 5: Si el visitante repite la ruta, se crea un registro nuevo y no se modifica el anterior.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: El visitante repite la ruta.
  - Entonces: Se crea un registro nuevo y no se modifica el anterior.
- Criterio 6: Los recorridos quedan en el historial de la ruta.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: El visitante solicita que se registre cada recorrido que hago de una ruta.
  - Entonces: Los recorridos quedan en el historial de la ruta.
- Criterio 7: El visitante puede ver la lista de sus recorridos, con su ruta, fechas y estado.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: El visitante solicita que se registre cada recorrido que hago de una ruta.
  - Entonces: El visitante puede ver la lista de sus recorridos, con su ruta, fechas y estado.

## 5. Restricciones técnicas

- Capa de datos: PostgreSQL alojado en Supabase y usado solo como PostgreSQL (sin Supabase Auth ni su API automática). La profesora aprobó RLS selectivo de PostgreSQL para las consultas (30/11/2026): su diseño está en el [contrato de seguridad](../../../docs/development/security.md). Objetos en el esquema `rutasvzla`. Las reglas de negocio se implementan en el gestor con restricciones, triggers, funciones y procedimientos en PL/pgSQL, y el gestor autoriza cada operación con roles y `GRANT`/`REVOKE`.
- Capa de aplicación: Next.js en el servidor (server actions y `server/db`). Abre la transacción, ejecuta `SET LOCAL ROLE` con el rol de la sesión y llama a la función o al procedimiento. No repite las reglas del gestor ni decide permisos por su cuenta.
- Capa de presentación: Next.js (server components y client components). Muestra los datos y los errores que devuelve el gestor; sus validaciones son solo de experiencia de usuario.
- Tablas propias: `recorrido`, `realiza`, `sobre`, `transita`. Nombres físicos según las [convenciones de base de datos](../../../docs/development/database-conventions.md).
- Claves foráneas hacia tablas de otras capacidades (se crean en `database/02_claves/`, después de todas las tablas):
  - `visitante` (VISITANTE), de `actores-identidades` (Valeria).
  - `ruta_turistica` (RUTA_TURISTICA), de `rutas-gestion` (Sebastián).
  - `hito` (HITO), de `patrimonio-hitos` (Javier). `transita` → `hito` va con `ON DELETE CASCADE`: según Eliminar hito, criterio 1, un hito que no forma parte de rutas ni tiene anclajes, eventos, evaluaciones o incidencias se elimina, y la HU no cuenta los recorridos entre lo que lo impide. Mientras el hito esté en una ruta, `conforma` → `hito` impide eliminarlo.
- Roles que actúan: `rol_visitante`.

## 6. Fuera de alcance

Cambiar el modelo relacional o agregar reglas sin fuente. Crear o alterar tablas de otras capacidades: solo se referencian o se leen, y cualquier cambio se coordina con su responsable.

## 7. Decisiones abiertas

- Al escribir la prueba SQL de cada historia, indicar qué RR de la sección 3 cubre.
- Acordar con Javier y Valeria los datos de prueba de las tablas referidas.

## 8. Decisiones de implementación

Aprobadas por Sebastián Armas el 27/11/2026, junto con la especificación. No agregan reglas: aplican las RR, los criterios y las [convenciones de base de datos](../../../docs/development/database-conventions.md) a casos que el informe no detalla.

- Ciclo: iniciar crea `recorrido`, `realiza` con el visitante de la sesión y `sobre`, con la hora de inicio del gestor; registrar el paso por un hito inserta en `transita` con la hora del gestor; terminar guarda la hora de fin y el estado. Las horas las pone el gestor, no el navegador. No hay rutinas para modificar un recorrido terminado ni para eliminarlo (criterios 5 y 6).
- RR-112, RR-114 y RR-115 se verifican cuando se escribe el recorrido (al iniciarlo, registrar un paso o terminarlo), no cuando la ruta cambia después: modificar la secuencia o la visibilidad de una ruta no invalida el historial.
- Autorización por registro: solo el visitante de `realiza` registra pasos y termina su recorrido, y la lista del criterio 7 devuelve solo los suyos.
- Rutinas (05/12/2026, aprobado por Sebastián Armas el 05/12/2026): las horas salen de `clock_timestamp()`, para que dos pasos de la misma transacción no tengan la misma hora. Un recorrido terminado rechaza pasos y otro final con SQLSTATE `55000`. La ruta privada de otro visitante, al iniciar, y el recorrido de otro visitante responden igual que uno que no existe (`no_data_found`). El detalle de un recorrido propio lista los hitos de su ruta en orden, con la hora del paso o `NULL` si todavía no pasó (criterio 3).
- Datos de la lista para V06 (05/12/2026, decidido en sesión autónoma; pendiente de confirmar por Sebastián Armas): además de la clave de la ruta, las fechas, el estado y los pasos, `fn_consultar_mis_recorridos` devuelve el tipo de la ruta, el total de hitos de su secuencia y, solo mientras el recorrido está en curso, los segundos transcurridos desde el inicio según la hora del gestor (`NULL` en uno terminado). Son los datos de la vista V06 aprobada (progreso «n de m hitos» y tiempo en curso); no agregan reglas.
