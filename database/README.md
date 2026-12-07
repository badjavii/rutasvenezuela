# Base de datos

Scripts de PostgreSQL de RutasVenezuela, en el esquema `rutasvzla`. El orden, los nombres y la regla de un archivo por capacidad están en las [convenciones de base de datos](../docs/development/database-conventions.md).

```text
database/
├── 00_esquema.sql     # pgcrypto en extensions, esquema y roles base; común, no crea tablas
├── 01_tablas/         # CREATE TABLE sin claves foráneas, un archivo por capacidad
├── 02_claves/         # claves foráneas, un archivo por capacidad
├── 03_reglas/         # vistas, triggers, funciones y procedimientos (SQL y PL/pgSQL)
├── 04_seguridad/      # GRANT/REVOKE, propiedad de rutinas y RLS selectivo
├── 05_datos/          # datos iniciales de demostración
├── tests/             # pruebas SQL y fixtures/
├── jobs/              # instalación de tareas programadas
├── demo-acceso.sql    # aprovisionamiento de hashes de cuentas ficticias
├── build.sql          # construye las fases 00 a 05 con \ir, en una transacción
└── test.sql           # ejecuta las pruebas SQL en el orden establecido
```

Requiere PostgreSQL 16 o posterior; la revisión de GitHub usa PostgreSQL 17. Los scripts principales se ejecutan mediante `psql`, que interpreta los metacomandos como `\ir`, `\if` y `\gset`.

## Construcción y pruebas

Construir la base desde cero y probarla con los datos de demostración:

```bash
psql "$ADMIN_DATABASE_URL" -f database/build.sql
psql "$ADMIN_DATABASE_URL" -f database/test.sql
```

Para construir y probar sin los datos iniciales de demostración, usar el mismo parámetro en ambos scripts:

```bash
psql "$ADMIN_DATABASE_URL" -v load_demo_data=false -f database/build.sql
psql "$ADMIN_DATABASE_URL" -v load_demo_data=false -f database/test.sql
```

El parámetro `load_demo_data` vale `true` por defecto. `build.sql` omite la fase 05 cuando es `false`; `test.sql` omite las cuatro comprobaciones de datos persistentes, no las demás pruebas. El script de pruebas no detecta automáticamente el modo de construcción.

`ADMIN_DATABASE_URL` es la cadena de conexión del administrador de la base (`postgres` en el entorno local). Va en el entorno o en un `.env` que no se sube al repositorio. La conexión debe tener autoridad suficiente para aprovisionar los roles y extensiones, y ejecutar los cambios de autorización de sesión de las pruebas. No utilizar las cuentas técnicas de la aplicación.

**Advertencia:** `build.sql` borra y recrea el esquema `rutasvzla` y modifica la configuración de roles y membresías del clúster, aunque conserva los roles existentes. No es una migración incremental. Usar una instancia local desechable o un proyecto de Supabase dedicado a pruebas sin datos que deban conservarse, previa verificación de los permisos del administrador gestionado. No ejecutar la reconstrucción ni las pruebas de escritura en el entorno compartido o de producción.

La revisión de GitHub «Base de datos» corre `build.sql` dos veces (para comprobar que se puede repetir) y `test.sql` en un PostgreSQL limpio en cada PR.

La suite incluye 47 scripts, de los cuales 43 se ejecutan siempre y cuatro dependen de `load_demo_data`. `ON_ERROR_STOP` detiene `psql` ante el primer error no controlado. Las aserciones PL/pgSQL deben permanecer habilitadas. Los fixtures se incluyen desde las pruebas que los necesitan; no se ejecutan como suites independientes.

Cada prueba gestiona su propia transacción. La mayoría revierte sus datos mediante `ROLLBACK`, que no recupera los valores consumidos de las secuencias. `tests/renombrar-municipio.sql` es una excepción: confirma el fixture, revierte el renombrado y confirma la limpieza en una tercera transacción. Un fallo intermedio puede dejar datos de ensayo persistentes. Por ello no se debe envolver toda la suite en otra transacción.

## Cuentas técnicas y seguridad

Las contraseñas independientes de `app_rv`, `app_rv_auth` y `app_rv_admin` no están en los scripts. Aprovisionarlas por un canal privado; no usar la misma contraseña ni guardar secretos en Git. Ejemplo interactivo en psql:

```sql
\password app_rv
\password app_rv_auth
\password app_rv_admin
```

Las cuentas técnicas se separan por operaciones funcionales, autenticación y administración. Las rutinas ordinarias se crean bajo `rv_owner`; las cuatro rutinas de lectura sujetas a RLS selectivo tienen como propietario a `rv_reader`. Los roles funcionales y la identidad lógica de la cuenta son controles distintos. Consultar el [contrato de seguridad](../docs/development/security.md) y la [guía de despliegue](../docs/development/deployment.md).

## Consultas sin subconsultas en el SELECT ni en el FROM

La profesora no acepta una consulta dentro del `SELECT` ni dentro del `FROM`, y `WITH` no se vio en clase. En el `WHERE` y el `HAVING` sí valen `IN`, `NOT IN`, `EXISTS`, `NOT EXISTS`, `ANY` y `ALL`, y entre consultas `UNION`, `INTERSECT` y `EXCEPT`. Las consultas del proyecto usan estas formas:

- **Listas hijas y conteos por fila** (los idiomas de un guía, los hitos de una ruta): una vista que agrupa la tabla hija por su clave (`CREATE VIEW v_guia_idiomas AS SELECT … GROUP BY …`), unida con `LEFT JOIN` y `COALESCE` para las filas sin hijos.
- **Pasos intermedios** (lo que antes era una cadena `WITH`): una vista por paso, como los V1, V2 de la clase de álgebra relacional. Lo que depende de los parámetros (la ruta, el modo) se filtra en el `WHERE` de la función.
- **Reportes con rango de fechas** (`fn_reporte_afluencia`, `fn_tiempos_ruta`, `fn_desvios_ruta`): un cursor explícito recorre las filas del reporte y cada dato se calcula con su propio `SELECT … INTO`.

Las vistas no reciben `GRANT`: solo las leen las funciones `SECURITY DEFINER`, que comprueban la cuenta. `python3 scripts/validate_sql_nesting.py` rechaza una subconsulta nueva en el `SELECT` o el `FROM`, un `EXISTS` o un `IN` dentro de la lista del `SELECT`, y un `WITH`. Los archivos que faltan por reescribir están en `scripts/sql_nesting_baseline.txt` y esa lista solo puede bajar. Corre en la revisión «Base de datos» antes del build.

## RR-91 y concurrencia

La lógica de vencimiento se prueba sin pg_cron mediante `fn_actualizar_vencimientos(fecha)`. `fn_sincronizar_incidencias()` calcula el día de Venezuela. En un entorno desechable aprobado, tras habilitar pg_cron y comprobar el ejecutor, instalar el job con `psql "$ADMIN_DATABASE_URL" -f database/jobs/incidencias-vencimientos.sql`. El nombre del job es estable; la frecuencia inicial propuesta es un minuto. La regla es periódica, no una garantía de ejecución instantánea; una prórroga concurrente posterior al cálculo se refleja en la siguiente ejecución. Verificar el propietario, las ejecuciones y los errores desde `cron.job` y `cron.job_run_details`. El CI estándar no instala pg_cron.

La prueba `../tests/integration/database/concurrencia.py` usa conexiones reales independientes, solo en una instancia desechable de CI (`RV_CONCURRENCY_TEST=1`). Crea fixtures aislados, comprueba el bloqueo y el resultado final, y elimina los fixtures al terminar. No ejecutar sobre la base compartida.

Las pruebas de concurrencia Python están fuera de las pruebas SQL. La suite SQL tampoco sustituye las comprobaciones de los pools de conexión, cookies, TLS ni la instalación y ejecución efectiva del trabajo RR-91.

## Datos iniciales de demostración

`build.sql` carga por defecto el catálogo territorial, hitos, categorías, coordenadas, horarios y eventos, así como datos de movilidad, actores, rutas, recorridos, instituciones, incidencias, evaluaciones, credenciales y promociones. Son datos ficticios excepto los nombres de las divisiones territoriales de referencia. El catálogo contiene los diez municipios pedidos por Sebastián. Los responsables agregan sus scripts en la fase 05, después de las dependencias. El orden de carga está documentado en `build.sql`.

### Acceso de las cuentas ficticias

Después de construir con datos de demostración, `demo-acceso.sql` permite fijar una contraseña común de al menos 12 caracteres para las cuentas seleccionadas mediante los prefijos `DEMO-`, `RTN-DEMO-` y `J-DEMO-`. Reemplaza sus hashes mediante pgcrypto, sin cambiar identificadores, asociaciones ni contraseñas de los logins técnicos.

Ejecutar en una sesión administrativa local privada de `psql`, desde la raíz del repositorio:

```bash
psql "$ADMIN_DATABASE_URL"
```

```sql
\prompt 'Contraseña de demostración: ' demo_clave
\i database/demo-acceso.sql
\unset demo_clave
\unset clave_fijada
\q
```

La entrada de `\prompt` puede ser visible en la terminal. Evitar compartir pantalla, habilitar trazas o registrar sentencias que contengan el secreto. `\gset` evita imprimir el resultado de `set_config`, pero no garantiza confidencialidad. Si la ejecución falla, cerrar la sesión y comprobar el resultado antes de reintentar.

El guía de ejemplo se identifica mediante RTN `RTN-DEMO-001`, licencia `LIC-CCS-101` y la contraseña aprovisionada. La actualización afecta únicamente a los identificadores de cuenta que coinciden con los filtros del script; no revoca automáticamente sesiones emitidas anteriormente. No utilizar con cuentas operativas ni almacenar la contraseña en Git.

## Documentación del código SQL

Consultar las [convenciones documentales SQL y los identificadores SDD](../docs/development/sql-documentation.md). El código utiliza bloques `/** ... */` de estilo Doxygen, con separación entre etiquetas y referencias `@see` independientes. Los encabezados conservan la autoría declarada y vinculan las capacidades con su especificación y, cuando corresponde, sus HU y RR.

La documentación de tablas y claves distingue restricciones locales y referenciales; la de rutinas, vistas y triggers explica firmas, resultados, eventos, excepciones y contexto de seguridad. Los archivos de datos describen su origen y dependencias; los scripts de prueba, sus escenarios, fixtures y resultados esperados. Los trabajos programados y scripts principales documentan sus parámetros, permisos, orden de ejecución y límites transaccionales.

Estas etiquetas son comentarios y no controles adicionales del gestor. No se ha configurado extracción automática de SQL ni generado documentación HTML con Doxygen. Una modificación exclusivamente documental debe conservar el SQL ejecutable, los metacomandos de `psql`, los literales y el orden original. Revisar las diferencias sin comentarios y ejecutar las pruebas de regresión antes de integrar los cambios.

Para cambiar entre base local y Supabase, consultar la [guía de despliegue](../docs/development/deployment.md). La compatibilidad del aprovisionamiento administrativo con Supabase debe verificarse antes del despliegue remoto.