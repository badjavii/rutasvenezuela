# Especificación: reportes afluencia

**Identificador SDD:** `SDD-MR-07`

## 1. Objetivo

Describir el comportamiento verificable de reportes afluencia: 1 historia de Sebastián Armas (RP-3), conforme a la primera entrega.

## 2. Requisitos funcionales

- Afluencia y calidad percibida por ruta: «Como institución turística, o como funcionario de ella, quiero ver la afluencia y la calificación de cada ruta, para tomar decisiones de planificación.».

## 3. Reglas de negocio

No tiene RR propias: el capítulo 7 de la primera entrega escribe cada RR sobre una relación, y esta capacidad no tiene tablas. Las RR de las tablas que consulta las implementan sus dueños.

## 4. Criterios de aceptación

### Afluencia y calidad percibida por ruta

- Criterio 1: Para cada ruta muestra cuántos recorridos se iniciaron, cuántos se completaron y cuántos se abandonaron, y el porcentaje de finalización.
  - Dado: La institución turística, o funcionario de ella inició sesión con su rol.
  - Cuando: La institución turística, o funcionario de ella solicita ver la afluencia y la calificación de cada ruta.
  - Entonces: Para cada ruta muestra cuántos recorridos se iniciaron, cuántos se completaron y cuántos se abandonaron, y el porcentaje de finalización.
- Criterio 2: Muestra la calificación promedio y la seguridad percibida promedio de todas sus evaluaciones, incluidas las de un mismo visitante en viajes distintos.
  - Dado: La institución turística, o funcionario de ella inició sesión con su rol.
  - Cuando: La institución turística, o funcionario de ella solicita ver la afluencia y la calificación de cada ruta.
  - Entonces: Muestra la calificación promedio y la seguridad percibida promedio de todas sus evaluaciones, incluidas las de un mismo visitante en viajes distintos.
- Criterio 3: Se puede filtrar por rango de fechas.
  - Dado: La institución turística, o funcionario de ella inició sesión con su rol.
  - Cuando: La institución turística, o funcionario de ella solicita ver la afluencia y la calificación de cada ruta.
  - Entonces: Se puede filtrar por rango de fechas.
- Criterio 4: Muestra el hito más visitado de la ruta, según los hitos por los que pasaron sus recorridos.
  - Dado: La institución turística, o funcionario de ella inició sesión con su rol.
  - Cuando: La institución turística, o funcionario de ella solicita ver la afluencia y la calificación de cada ruta.
  - Entonces: Muestra el hito más visitado de la ruta, según los hitos por los que pasaron sus recorridos.
- Criterio 5: La institución o su funcionario ven las rutas de los municipios donde la institución tiene competencia, y pueden filtrar por estado y municipio.
  - Dado: La institución turística, o funcionario de ella inició sesión con su rol.
  - Cuando: La institución turística, o funcionario de ella solicita ver la afluencia y la calificación de cada ruta.
  - Entonces: La institución o su funcionario ven las rutas de los municipios donde la institución tiene competencia, y pueden filtrar por estado y municipio.
- Criterio 6: No se listan las rutas dinámicas privadas de los visitantes.
  - Dado: La institución turística, o funcionario de ella inició sesión con su rol.
  - Cuando: La institución turística, o funcionario de ella solicita ver la afluencia y la calificación de cada ruta.
  - Entonces: No se listan las rutas dinámicas privadas de los visitantes.

## 5. Restricciones técnicas

- Capa de datos: PostgreSQL alojado en Supabase y usado solo como PostgreSQL (sin Supabase Auth ni su API automática). La profesora aprobó RLS selectivo de PostgreSQL para las consultas (30/11/2026): su diseño está en el [contrato de seguridad](../../../docs/development/security.md). Objetos en el esquema `rutasvzla`. Las reglas de negocio se implementan en el gestor con restricciones, triggers, funciones y procedimientos en PL/pgSQL, y el gestor autoriza cada operación con roles y `GRANT`/`REVOKE`.
- Capa de aplicación: Next.js en el servidor (server actions y `server/db`). Abre la transacción, ejecuta `SET LOCAL ROLE` con el rol de la sesión y llama a la función o al procedimiento. No repite las reglas del gestor ni decide permisos por su cuenta.
- Capa de presentación: Next.js (server components y client components). Muestra los datos y los errores que devuelve el gestor; sus validaciones son solo de experiencia de usuario.
- No tiene tablas propias: consulta tablas de otras capacidades con funciones o vistas de solo lectura.
- Roles que actúan: `rol_ente`, `rol_funcionario`.

## 6. Fuera de alcance

Cambiar el modelo relacional o agregar reglas sin fuente. Crear o alterar tablas de otras capacidades: solo se referencian o se leen, y cualquier cambio se coordina con su responsable.

## 7. Decisiones abiertas

- Al escribir la prueba SQL de cada historia, indicar qué RR de la sección 3 cubre.
- Las tablas que lee cada consulta están en la sección 8.

## 8. Decisiones de implementación

Aprobadas por Sebastián Armas el 27/11/2026, junto con la especificación. No agregan reglas: aplican las RR, los criterios y las [convenciones de base de datos](../../../docs/development/database-conventions.md) a casos que el informe no detalla.

- Iniciados son todos los recorridos de la ruta en el rango, incluidos los que siguen en curso. El porcentaje de finalización es completados entre iniciados.
- Rango de fechas: los recorridos por su hora de inicio y las evaluaciones por `fecha_emision`.
- Competencia: el ente ve los municipios de su `competencia`; el funcionario, los del ente al que pertenece (`pertenece_a`).
- Lee: `ruta_turistica`, `ruta_dinamica`, `conforma`, `recorrido`, `sobre` y `transita` (propias); `evaluacion_experiencia`, `evalua_ruta`, `competencia` y `cuenta_ente_publico` (Javier); `pertenece_a` y `cuenta_funcionario` (Valeria). `conforma` solo desempata el hito más visitado.
- Consulta (05/12/2026, aprobado por Sebastián Armas el 05/12/2026): `fn_reporte_afluencia`, para `rol_ente` y `rol_funcionario`. Como `sp_reportar_incidencia`, elige la identidad según el rol de la sesión: `fn_ente_actual()` o `fn_funcionario_actual()`. Una cuenta que no corresponde al rol responde `42501`.
- Resultado: una fila por ruta, también las que no tienen recorridos, con ceros y sin porcentaje ni promedios. El porcentaje y los promedios van con dos decimales. El hito más visitado es el de más filas en `transita`; si dos empatan, gana el de menor orden en la ruta. Se devuelve el nombre del hito y sus pasos. El rango de fechas incluye sus dos extremos, y un rango invertido responde `22023`. Los filtros de estado y municipio solo acotan la competencia: fuera de ella, la lista viene vacía.
- Competencia para V21 (05/12/2026, decidido en sesión autónoma; pendiente de confirmar por Sebastián Armas): `fn_competencia_afluencia()`, para `rol_ente` y `rol_funcionario` con la misma identidad que `fn_reporte_afluencia`, devuelve la denominación del ente y los municipios de su `competencia`. La vista los usa para decir a nombre de qué institución se consulta y para ofrecer solo esos municipios como filtro (criterio 5). `fn_consultar_territorio_conservacion` (RP-1, de Javier) no sirve, porque solo la ejecuta el ente. Lee además `ente_publico` (Javier).
