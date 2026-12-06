# Base de datos

Scripts de PostgreSQL de RutasVenezuela, en el esquema `rutasvzla`. El orden, los nombres y la regla de un archivo por capacidad están en las [convenciones de base de datos](../docs/development/database-conventions.md).

```text
database/
├── 00_esquema.sql     # pgcrypto en extensions, esquema y roles base; común, no crea tablas
├── 01_tablas/         # CREATE TABLE sin claves foráneas, un archivo por capacidad
├── 02_claves/         # claves foráneas, un archivo por capacidad
├── 03_reglas/         # triggers, funciones y procedimientos (PL/pgSQL)
├── 04_seguridad/      # GRANT/REVOKE a los roles de actor
├── 05_datos/          # datos de prueba
├── tests/             # pruebas SQL y fixtures
├── jobs/              # instalación de tareas programadas
├── demo-acceso.sql    # contraseña de cuentas ficticias
├── build.sql          # ejecuta todo en orden con \ir, en una transacción
└── test.sql           # corre las pruebas de tests/
```

Requiere PostgreSQL 16 o posterior; la revisión de GitHub usa PostgreSQL 17.

Construir la base desde cero y probarla (borra y recrea el esquema `rutasvzla`; los roles se conservan):

```bash
psql "$ADMIN_DATABASE_URL" -f database/build.sql
psql "$ADMIN_DATABASE_URL" -f database/test.sql
```

`ADMIN_DATABASE_URL` es la cadena de conexión del administrador de la base (`postgres`). Va en el entorno o en un `.env` que no se sube al repositorio. Usar una instancia local desechable o un proyecto de Supabase dedicado a pruebas sin datos que deban conservarse. No ejecutar la reconstrucción en el entorno compartido o de producción.

Las contraseñas independientes de `app_rv`, `app_rv_auth` y `app_rv_admin` no están en los scripts. Aprovisionarlas por un canal privado; no usar la misma contraseña ni guardar secretos en Git. Ejemplo interactivo en psql:

```sql
\password app_rv
\password app_rv_auth
\password app_rv_admin
```

La revisión de GitHub «Base de datos» corre `build.sql` dos veces (para comprobar que se puede repetir) y `test.sql` en un PostgreSQL limpio en cada PR.

## Consultas sin subconsultas en el SELECT ni en el FROM

La profesora no acepta una consulta dentro del `SELECT` ni dentro del `FROM`, y `WITH` no se vio en clase. En el `WHERE` y el `HAVING` sí valen `IN`, `NOT IN`, `EXISTS`, `NOT EXISTS`, `ANY` y `ALL`, y entre consultas `UNION`, `INTERSECT` y `EXCEPT`. Las consultas del proyecto usan estas formas:

- **Listas hijas y conteos por fila** (los idiomas de un guía, los hitos de una ruta): una vista que agrupa la tabla hija por su clave (`CREATE VIEW v_guia_idiomas AS SELECT … GROUP BY …`), unida con `LEFT JOIN` y `COALESCE` para las filas sin hijos.
- **Pasos intermedios** (lo que antes era una cadena `WITH`): una vista por paso, como los V1, V2 de la clase de álgebra relacional. Lo que depende de los parámetros (la ruta, el modo) se filtra en el `WHERE` de la función.
- **Reportes con rango de fechas** (`fn_reporte_afluencia`, `fn_tiempos_ruta`, `fn_desvios_ruta`): un cursor explícito recorre las filas del reporte y cada dato se calcula con su propio `SELECT … INTO`.

Las vistas no reciben `GRANT`: solo las leen las funciones `SECURITY DEFINER`, que comprueban la cuenta. `python3 scripts/validate_sql_nesting.py` rechaza una subconsulta nueva en el `SELECT` o el `FROM`, un `EXISTS` o un `IN` dentro de la lista del `SELECT`, y un `WITH`. Los archivos que faltan por reescribir están en `scripts/sql_nesting_baseline.txt` y esa lista solo puede bajar. Corre en la revisión «Base de datos» antes del build.

## RR-91 y concurrencia

La lógica de vencimiento se prueba sin pg_cron mediante `fn_actualizar_vencimientos(fecha)`. `fn_sincronizar_incidencias()` calcula el día de Venezuela. En un entorno desechable aprobado, tras habilitar pg_cron y comprobar el ejecutor, instalar el job con `psql "$ADMIN_DATABASE_URL" -f database/jobs/incidencias-vencimientos.sql`. El nombre del job es estable; la frecuencia inicial propuesta es un minuto. La regla es periódica, no una garantía de ejecución instantánea; una prórroga concurrente posterior al cálculo se refleja en la siguiente ejecución. Verificar el propietario, las ejecuciones y los errores desde cron.job y cron.job_run_details. El CI estándar no instala pg_cron.

La prueba `../tests/integration/database/concurrencia.py` usa conexiones reales independientes, solo en una instancia desechable de CI (`RV_CONCURRENCY_TEST=1`). Crea fixtures aislados, comprueba el bloqueo y el resultado final, y elimina los fixtures al terminar. No ejecutar sobre la base compartida.

Las pruebas de concurrencia Python están fuera de las pruebas SQL. Los fixtures se incluyen desde las pruebas que los necesitan; no se ejecutan como suites independientes.

## Datos iniciales de demostración

`build.sql` carga por defecto el catálogo territorial, hitos, categorías, coordenadas, horarios y eventos. Son datos ficticios excepto los nombres de las divisiones territoriales de referencia. El catálogo contiene los diez municipios pedidos por Sebastián. Los responsables agregan sus scripts en la fase 05, después de las dependencias. Para una construcción sin datos de ejemplo: `psql "$ADMIN_DATABASE_URL" -v load_demo_data=false -f database/build.sql`. El build sigue siendo destructivo y no debe ejecutarse sobre una base compartida sin coordinación.

## Documentación del código SQL

Consultar las [convenciones documentales SQL y los identificadores SDD](../docs/development/sql-documentation.md). Las etiquetas de estilo Doxygen documentan contratos y restricciones; son comentarios, no controles adicionales del gestor. Para cambiar entre base local y Supabase, consultar la [guía de despliegue](../docs/development/deployment.md). La compatibilidad del aprovisionamiento administrativo con Supabase debe verificarse antes del despliegue remoto.
