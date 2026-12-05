# Base de datos

Scripts de PostgreSQL de RutasVenezuela, en el esquema `rutasvzla`. El orden, los nombres y la regla de un archivo por capacidad están en las [convenciones de base de datos](../docs/development/database-conventions.md).

```text
database/
├── 00_esquema.sql     # pgcrypto en extensions, esquema y roles base; común, no crea tablas
├── 01_tablas/         # CREATE TABLE sin claves foráneas, un archivo por capacidad (implementación en curso)
├── 02_claves/         # claves foráneas, un archivo por capacidad (implementación en curso)
├── 03_reglas/         # triggers, funciones y procedimientos (PL/pgSQL)
├── 04_seguridad/      # GRANT/REVOKE a los roles de actor
├── 05_datos/          # datos de prueba
├── tests/             # pruebas SQL (BEGIN … ROLLBACK)
├── build.sql          # ejecuta todo en orden con \ir, en una transacción
└── test.sql           # corre las pruebas de tests/
```

Requiere PostgreSQL 16 o posterior; la revisión de GitHub usa PostgreSQL 17.

Construir la base desde cero y probarla (borra y recrea el esquema `rutasvzla`; los roles se conservan):

```bash
psql "$DATABASE_URL" -f database/build.sql
psql "$DATABASE_URL" -f database/test.sql
```

`DATABASE_URL` es la cadena de conexión del administrador de la base (`postgres`). Va en el entorno o en un `.env` que no se sube al repositorio. Usar una instancia local desechable o un proyecto de Supabase dedicado a pruebas sin datos que deban conservarse. No ejecutar la reconstrucción en el entorno compartido o de producción.

Las contraseñas independientes de `app_rv`, `app_rv_auth` y `app_rv_admin` no están en los scripts. Aprovisionarlas por un canal privado; no usar la misma contraseña ni guardar secretos en Git. Ejemplo interactivo en psql:

```sql
\password app_rv
\password app_rv_auth
\password app_rv_admin
```

La revisión de GitHub «Base de datos» corre `build.sql` dos veces (para comprobar que se puede repetir) y `test.sql` en un PostgreSQL limpio en cada PR.

## RR-91 y concurrencia

La lógica de vencimiento se prueba sin pg_cron mediante `fn_actualizar_vencimientos(fecha)`. `fn_sincronizar_incidencias()` calcula el día de Venezuela. En un entorno desechable aprobado, tras habilitar pg_cron y comprobar el ejecutor, instalar el job con `psql "$DATABASE_URL" -f database/jobs/incidencias-vencimientos.sql`. El nombre del job es estable; la frecuencia inicial propuesta es un minuto. La regla es periódica, no una garantía de ejecución instantánea; una prórroga concurrente posterior al cálculo se refleja en la siguiente ejecución. Verificar el propietario, las ejecuciones y los errores desde cron.job y cron.job_run_details. El CI estándar no instala pg_cron.

La prueba `../tests/integration/database/concurrencia.py` usa conexiones reales independientes, solo en una instancia desechable de CI (`RV_CONCURRENCY_TEST=1`). Crea fixtures aislados, comprueba el bloqueo y el resultado final, y elimina los fixtures al terminar. No ejecutar sobre la base compartida.

Las pruebas de concurrencia Python están fuera de las pruebas SQL. Las plantillas vacías de capacidad son puntos de extensión de build.sql, no implementaciones.

## Datos iniciales de demostración

`build.sql` carga por defecto el catálogo territorial, hitos, categorías, coordenadas, horarios y eventos. Son datos ficticios excepto los nombres de las divisiones territoriales de referencia. El catálogo contiene los diez municipios pedidos por Sebastián. Los responsables agregan sus scripts en la fase 05, después de las dependencias. Para una construcción sin datos de ejemplo: `psql "$DATABASE_URL" -v load_demo_data=false -f database/build.sql`. El build sigue siendo destructivo y no debe ejecutarse sobre una base compartida sin coordinación.
