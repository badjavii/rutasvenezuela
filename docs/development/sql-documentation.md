# Identificadores y convenciones documentales SQL

Los identificadores SDD son referencias estables de documentación, no nuevas HU ni RR. El catálogo no modifica las especificaciones académicas. `inicio-sesion.sql` comparte SDD-AC-01 (sección 8) y contiene una tabla técnica, no una relación académica.

| Identificador | Especificación |
|---|---|
| `SDD-AC-01` | [actores-identidades](../../specs/actors-commerce/actores-identidades/spec.md) |
| `SDD-AC-02` | [actores-comercios](../../specs/actors-commerce/actores-comercios/spec.md) |
| `SDD-AC-03` | [credenciales-gestion](../../specs/actors-commerce/credenciales-gestion/spec.md) |
| `SDD-AC-04` | [promociones-experiencias](../../specs/actors-commerce/promociones-experiencias/spec.md) |
| `SDD-AC-05` | [evaluaciones-consulta](../../specs/actors-commerce/evaluaciones-consulta/spec.md) |
| `SDD-AC-06` | [reportes-promociones](../../specs/actors-commerce/reportes-promociones/spec.md) |
| `SDD-MR-01` | [guias-contrataciones](../../specs/mobility-routes/guias-contrataciones/spec.md) |
| `SDD-MR-02` | [movilidad-paradas](../../specs/mobility-routes/movilidad-paradas/spec.md) |
| `SDD-MR-03` | [movilidad-vias-y-tramos](../../specs/mobility-routes/movilidad-vias-y-tramos/spec.md) |
| `SDD-MR-04` | [rutas-gestion](../../specs/mobility-routes/rutas-gestion/spec.md) |
| `SDD-MR-05` | [rutas-recorridos](../../specs/mobility-routes/rutas-recorridos/spec.md) |
| `SDD-MR-06` | [movilidad-servicios-y-transbordos](../../specs/mobility-routes/movilidad-servicios-y-transbordos/spec.md) |
| `SDD-MR-07` | [reportes-afluencia](../../specs/mobility-routes/reportes-afluencia/spec.md) |
| `SDD-MR-08` | [rutas-tiempos-y-desvios](../../specs/mobility-routes/rutas-tiempos-y-desvios/spec.md) |
| `SDD-TP-01` | [evaluaciones-publicacion](../../specs/territory-heritage/evaluaciones-publicacion/spec.md) |
| `SDD-TP-02` | [incidencias-gestion](../../specs/territory-heritage/incidencias-gestion/spec.md) |
| `SDD-TP-03` | [instituciones-entes](../../specs/territory-heritage/instituciones-entes/spec.md) |
| `SDD-TP-04` | [patrimonio-anclajes-3d](../../specs/territory-heritage/patrimonio-anclajes-3d/spec.md) |
| `SDD-TP-05` | [patrimonio-eventos](../../specs/territory-heritage/patrimonio-eventos/spec.md) |
| `SDD-TP-06` | [patrimonio-hitos](../../specs/territory-heritage/patrimonio-hitos/spec.md) |
| `SDD-TP-07` | [territorio-catalogo](../../specs/territory-heritage/territorio-catalogo/spec.md) |
| `SDD-TP-08` | [reportes-conservacion](../../specs/territory-heritage/reportes-conservacion/spec.md) |
| `SDD-TP-09` | [reportes-seguridad-rutas](../../specs/territory-heritage/reportes-seguridad-rutas/spec.md) |

La referencia transversal `SDD-SEG` se reserva al [contrato de seguridad](security.md), no a una capacidad académica nueva.

## Convenciones para database/01_tablas

- Encabezado `/** ... */` con `@file`, `@author`, `@brief`, `@spec`, `@tables` y `@note`. Preservar autoría original y enumerar los objetos en orden de creación.
- Documentar `SET search_path`, cada tabla y cada índice explícito. No inferir garantías de seguridad que el código no establece.
- `@restriction` enumera las RR relacionadas; `@details` distingue restricciones declarativas locales de FK (fase 02) y reglas entre filas, tablas o temporales (fase 03). Las etiquetas no implican por sí mismas que toda RR se implemente en la tabla.
- Comentario `-- RR-n: ...` junto al atributo o constraint cuando corresponda; no inventar RR para una decisión de implementación o una tabla técnica.
- `@security` para información sensible o límites de acceso. `@spec`, `@tables`, `@restriction` y `@security` son convenciones propias inspiradas en Doxygen; no se ha configurado extracción automática de SQL ni generado HTML de Doxygen.
- La refactorización documental no cambia tipos, nombres, literales, restricciones, índices, orden ni sentencias. Revisar diferencias sin comentarios antes de fusionar.

Fuente de RR: [catálogo oficial](../requirements/relational-rules.csv).

## Convenciones para database/02_claves

- Conservar identificador SDD y autoría de fase 01; enumerar las tablas que reciben claves foráneas, no las tablas que solo se referencian.
- Documentar cada FK (también cuando varias restricciones comparten un ALTER TABLE) con `@references`, `@referential`, columnas de origen y destino, y `@restriction` cuando existe una RR relacionada. La referencia a una RR no implica que la FK la garantice íntegramente.
- Explicar el efecto de ON UPDATE y ON DELETE desde la fila referenciada hacia las filas dependientes; distinguir borrar una asociación de borrar una entidad. Si no se declaran acciones, el valor predeterminado de PostgreSQL es NO ACTION, no RESTRICT.
- Conservar las decisiones de HU y los efectos sobre historiales, especializaciones y catálogos. No atribuir a una FK participación total, exclusividad global ni autorización.
- Mantener las sentencias y agrupaciones ALTER TABLE originales; comprobar los tokens SQL antes y después, incluidos los literales.

## Convenciones para database/03_reglas

- Documentar cada función, procedimiento, vista y trigger con `@brief`, `@spec` y `@restriction` cuando corresponde. Identificar las RR de la implementación; conservar las justificaciones previas de diseño.
- `@param` identifica los parámetros de la firma, incluido el modo OUT/INOUT cuando corresponda. `@return` describe el tipo y significado del resultado; `@exception` identifica los errores declarados y su condición. No asumir que la lista de errores es exhaustiva.
- Explicar lecturas, escrituras, rutinas llamadas, bloqueos explícitos, contexto de identidad y decisiones de seguridad. `@pre` y `@post` solo para condiciones sustentadas por el código. Un SECURITY DEFINER no constituye autorización por sí solo.
- Para triggers: `@event`, `@timing` y `@granularity` identifican evento, momento y nivel. Documentar OLD/NEW, restricciones diferidas y dependencias de la función de disparo. Los bloques de generación dinámica conservan la sentencia original.
- Para vistas: describir origen, agregación y propiedad; no atribuirles aislamiento sin revisar RLS y permisos. Para las cuatro funciones de lectura sujetas a RLS, considerar su cambio de propietario en fase 04.
- Los comentarios no cambian el SQL ejecutable ni la firma; conservar también las notas históricas relevantes para la defensa.

## Convenciones para database/04_seguridad

- Documentar las concesiones y revocaciones por firma con `@role`, `@privilege` y `@see`. Diferenciar invocación de una rutina de acceso directo a tablas, y rol de identidad lógica de la cuenta.
- No afirmar que un GRANT garantiza por sí solo autorización por registro; comprobar las validaciones de fase 03 y las políticas aplicables. Un REVOKE a PUBLIC no elimina privilegios obtenidos mediante otras membresías.
- Para RLS, `@policy` identifica la política; explicar USING, el rol sujeto, el tipo de operación y el alcance de la autorización. Distinguir ENABLE de FORCE, propietario de tablas de propietario de funciones, y permisos a columnas de permisos a tablas completas.
- Documentar los cambios de rol y propietario y las concesiones temporales; el rol interno de lectura no debe quedar accesible como membresía de las cuentas técnicas de aplicación. Las escrituras conservan su autorización procedimental.
- Mantener la autoría declarada en el archivo, las firmas y todas las sentencias originales. Estas etiquetas son documentación, no nuevas comprobaciones de seguridad.

## Convenciones para database/05_datos

- Describir `@dataset`, `@source`, `@dependencies` y relaciones pobladas. Distinguir datos ficticios de referencias territoriales; preservar valores y fechas.
- Documentar dependencias de build.sql y contraseñas de demostración sin incluir secretos. No afirmar idempotencia si no está garantizada por las sentencias.

## Convenciones para database/tests

- `@test`, `@scenario`, `@expected` y `@fixture` describen el contrato del archivo y las dependencias de preparación. Conservar comentarios de cada caso y todas las aserciones, excepciones e instrucciones de psql.
- Los fixtures no son suites independientes; documentar su contexto de ejecución. ROLLBACK revierte los cambios transaccionales, no necesariamente el avance de secuencias. No inventar identificadores de prueba ni ampliar la cobertura por medio de comentarios.

## Convenciones para database/jobs y scripts principales

- `@schedule`, `@pre`, `@post`, `@security` y `@see` explican periodicidad, permisos, condiciones y verificación de ejecución de trabajos programados.
- Documentar variables de psql, dependencias, orden de fases, privilegios y límites de transacción. Advertir de la reconstrucción destructiva de build.sql y de la separación de secretos, scheduler y pruebas.
- Mantener intactos los metacomandos de psql, las sentencias, los datos y los cuerpos de PL/pgSQL.
