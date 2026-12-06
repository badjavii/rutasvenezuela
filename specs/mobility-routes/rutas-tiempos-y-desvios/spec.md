# Especificación: rutas tiempos y desvios

**Identificador SDD:** `SDD-MR-08`

## 1. Objetivo

Describir el comportamiento verificable de rutas tiempos y desvios: 2 historias de Sebastián Armas (VA-1, VA-2), conforme a la primera entrega.

## 2. Requisitos funcionales

- Tiempos reales de una ruta: «Como visitante quiero ver cuánto tardaron en promedio otros visitantes entre los hitos de una ruta y en qué hito suelen abandonarla, para planificar mi tiempo.».
- Desvío por incidencia: «Como visitante o guía quiero que el sistema me proponga un desvío cuando un tramo de mi ruta tiene una incidencia, para poder seguir el recorrido.».

## 3. Reglas de negocio

No tiene RR propias: el capítulo 7 de la primera entrega escribe cada RR sobre una relación, y esta capacidad no tiene tablas. Las RR de las tablas que consulta las implementan sus dueños.

## 4. Criterios de aceptación

### Tiempos reales de una ruta

- Criterio 1: Al elegir una ruta, el sistema muestra su secuencia de hitos y, por cada hito, el porcentaje de recorridos que pasó por él.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: Al elegir una ruta.
  - Entonces: El sistema muestra su secuencia de hitos y, por cada hito, el porcentaje de recorridos que pasó por él.
- Criterio 2: Indica el hito después del cual más recorridos se abandonan.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: El visitante solicita ver cuánto tardaron en promedio otros visitantes entre los hitos de una ruta y en qué hito suelen abandonarla.
  - Entonces: Indica el hito después del cual más recorridos se abandonan.
- Criterio 3: Muestra el tiempo promedio entre hitos consecutivos, calculado con la fecha y hora en que cada recorrido pasó por cada hito.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: El visitante solicita ver cuánto tardaron en promedio otros visitantes entre los hitos de una ruta y en qué hito suelen abandonarla.
  - Entonces: Muestra el tiempo promedio entre hitos consecutivos, calculado con la fecha y hora en que cada recorrido pasó por cada hito.
- Criterio 4: Se puede filtrar por rango de fechas.
  - Dado: El visitante inició sesión con su rol.
  - Cuando: El visitante solicita ver cuánto tardaron en promedio otros visitantes entre los hitos de una ruta y en qué hito suelen abandonarla.
  - Entonces: Se puede filtrar por rango de fechas.
- Criterio 5: Si la ruta no tiene recorridos registrados, el sistema lo indica. Por qué es propia: depende de que RECORRIDO sea una entidad con los hitos transitados y su fecha y hora, una corrección que este equipo hizo. No usa el módulo de recomendación del enunciado §1.
  - Dado: El visitante inició sesión con su rol; la ruta no tiene recorridos registrados.
  - Cuando: El visitante solicita ver cuánto tardaron en promedio otros visitantes entre los hitos de una ruta y en qué hito suelen abandonarla.
  - Entonces: El sistema lo indica.

### Desvío por incidencia

- Criterio 1: Si un tramo de la ruta tiene una incidencia en estado activa, el sistema avisa y propone el desvío al visitante o al guía; si está en estado preliminar, solo muestra un aviso informativo y no desvía.
  - Dado: El visitante o guía inició sesión con su rol; un tramo de la ruta tiene una incidencia en estado activa.
  - Cuando: El visitante o guía solicita que el sistema le proponga un desvío cuando un tramo de su ruta tiene una incidencia.
  - Entonces: El sistema avisa y propone el desvío al visitante o al guía; si está en estado preliminar, solo muestra un aviso informativo y no desvía.
- Criterio 2: El sistema muestra los tramos conectados al tramo afectado que no tienen incidencias activas y cuya vía permite el modo de transporte de quien recorre: en una ruta dinámica, su preferencia de transporte; en una ruta fija, el modo que elige el visitante o el guía.
  - Dado: El visitante o guía inició sesión con su rol.
  - Cuando: El visitante o guía solicita que el sistema le proponga un desvío cuando un tramo de su ruta tiene una incidencia.
  - Entonces: El sistema muestra los tramos conectados al tramo afectado que no tienen incidencias activas y cuya vía permite el modo de transporte de quien recorre: en una ruta dinámica, su preferencia de transporte; en una ruta fija, el modo que elige el visitante o el guía.
- Criterio 3: Si ningún tramo conectado cumple las condiciones, el sistema lo indica.
  - Dado: El visitante o guía inició sesión con su rol; ningún tramo conectado cumple las condiciones.
  - Cuando: El visitante o guía solicita que el sistema le proponga un desvío cuando un tramo de su ruta tiene una incidencia.
  - Entonces: El sistema lo indica.

## 5. Restricciones técnicas

- Capa de datos: PostgreSQL alojado en Supabase y usado solo como PostgreSQL (sin Supabase Auth ni su API automática). La profesora aprobó RLS selectivo de PostgreSQL para las consultas (30/11/2026): su diseño está en el [contrato de seguridad](../../../docs/development/security.md). Objetos en el esquema `rutasvzla`. Las reglas de negocio se implementan en el gestor con restricciones, triggers, funciones y procedimientos en PL/pgSQL, y el gestor autoriza cada operación con roles y `GRANT`/`REVOKE`.
- Capa de aplicación: Next.js en el servidor (server actions y `server/db`). Abre la transacción, ejecuta `SET LOCAL ROLE` con el rol de la sesión y llama a la función o al procedimiento. No repite las reglas del gestor ni decide permisos por su cuenta.
- Capa de presentación: Next.js (server components y client components). Muestra los datos y los errores que devuelve el gestor; sus validaciones son solo de experiencia de usuario.
- No tiene tablas propias: consulta tablas de otras capacidades con funciones o vistas de solo lectura.
- Roles que actúan: `rol_visitante`, `rol_guia`.

## 6. Fuera de alcance

Cambiar el modelo relacional o agregar reglas sin fuente. Crear o alterar tablas de otras capacidades: solo se referencian o se leen, y cualquier cambio se coordina con su responsable.

## 7. Decisiones abiertas

- Al escribir la prueba SQL de cada historia, indicar qué RR de la sección 3 cubre.
- Las tablas que lee cada consulta están en la sección 8.

## 8. Decisiones de implementación

Aprobadas por Sebastián Armas el 27/11/2026, junto con la especificación. No agregan reglas: aplican las RR, los criterios y las [convenciones de base de datos](../../../docs/development/database-conventions.md) a casos que el informe no detalla.

- Los tramos de una ruta (VA-2) son los tramos donde están sus hitos (`se_ubica_en`) y sus paradas (`esta_en`): la ruta no guarda tramos.
- VA-2 excluye los tramos conectados cuya vía tiene cierre total por mantenimiento. Es una interpretación, coherente con HU-05, criterio 3. Las conexiones se leen en los dos sentidos de `conecta`.
- VA-1: el porcentaje por hito es la parte de los recorridos de la ruta con fila en `transita` para ese hito; el hito de abandono es el último transitado por los recorridos abandonados; el tiempo entre hitos consecutivos sigue el `orden` de `conforma` con `fecha_hora_paso`. El rango de fechas se aplica a la hora de inicio del recorrido.
- Lee: `recorrido`, `sobre`, `transita`, `ruta_turistica`, `ruta_fija`, `ruta_dinamica`, `crea`, `conforma`, `usa`, `sirve`, `conecta`, `via`, `via_modo` y `esta_en` (propias); `se_ubica_en`, `incidencia` y `afecta_tramo` (Javier). `tramo` no hace falta: los tramos salen de `se_ubica_en`, `esta_en` y `conecta`.
- Consultas (05/12/2026, aprobado por Sebastián Armas el 05/12/2026): `fn_tiempos_ruta` (VA-1), solo para `rol_visitante`, y `fn_desvios_ruta` (VA-2), para `rol_visitante` y `rol_guia`. El visitante consulta una ruta fija, una dinámica pública o una dinámica suya; el guía, las rutas a las que está adscrito (`sirve`). Cualquier otra responde igual que una ruta que no existe (`no_data_found`).
- VA-1: la secuencia es la de hitos, porque las paradas no tienen paso en `transita`. El total cuenta solo los recorridos terminados (completados y abandonados), porque uno en curso todavía no tiene resultado; RP-3, en cambio, sí los cuenta como iniciados. Un recorrido abandonado sin pasos no suma abandonos a ningún hito. Si dos hitos empatan en abandonos, se marcan los dos. El tiempo desde el hito anterior promedia solo los recorridos que pasaron por los dos. Porcentaje y minutos van con dos decimales. El rango de fechas incluye sus dos extremos, y un rango invertido responde `22023`. Sin recorridos, la lista viene vacía y la interfaz muestra el aviso del criterio 5.
- VA-2: una fila por desvío, o una sola fila con el aviso `informativo` (solo preliminares) o `sin desvío` (criterio 3). En una ruta dinámica el modo es siempre su preferencia, como dice el criterio 2; en una fija, quien la recorre debe elegirlo y, sin él, el gestor responde `22023`. Las incidencias descartadas, vencidas y resueltas no cuentan, y una preliminar no impide usar un tramo como desvío.
- Resumen de VA-1 para V04 (05/12/2026, aprobado por Sebastián Armas el 05/12/2026): `fn_tiempos_ruta` devuelve en cada fila cuántos de los recorridos terminados del rango se completaron y cuántos se abandonaron, porque un recorrido abandonado antes del primer hito no aparece en los abandonos por hito. La vista muestra el tiempo promedio hasta el hito siguiente, que es el tiempo desde el anterior de la fila siguiente.
- Detalle de VA-2 para V06 (05/12/2026, decidido en sesión autónoma; pendiente de confirmar por Sebastián Armas): cada fila de `fn_desvios_ruta` lleva además el modo usado, las incidencias activas y preliminares del tramo afectado (número, severidad, estado y narrativa; las activas primero) y, si el tramo tiene alguna activa, todos sus tramos conectados con lo que descarta a cada uno: vía cerrada, modo no permitido o una incidencia activa (la de menor número). Son los datos de la tarjeta de desvío de la vista V06 aprobada, que muestra los tramos descartados con su motivo; los desvíos propuestos no cambian. En una ruta fija, mientras el visitante no elige el modo, la vista usa «a pie», como la vista aprobada. Si la ruta de un recorrido en curso dejó de ser visible para el visitante (una dinámica ajena que pasó a privada), la vista no propone desvío.
