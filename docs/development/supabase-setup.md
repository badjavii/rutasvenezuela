# Preparación del entorno Supabase

Estado: guía de preparación; proyecto aún no conectado ni verificado desde el repositorio. Supabase alojará PostgreSQL; Next.js accederá mediante el controlador pg y tres cuentas técnicas independientes (app_rv, app_rv_auth, app_rv_admin). No se usan Supabase Auth ni la Data API para el esquema rutasvzla.

## 1. Crear un entorno desechable

Crear un proyecto de desarrollo exclusivo para RutasVenezuela (por ejemplo, rutasvenezuela-dev). Confirmar PostgreSQL 16 o posterior, idealmente 17 para coincidir con CI. No exponer rutasvzla en la configuración de esquemas de Data API; si no se utiliza la Data API, desactivarla. Mantener el proyecto de presentación y sus credenciales separado de cualquier proyecto con datos que se deban conservar.

## 2. Conexión de administración

En Connect del dashboard usar conexión directa si la red admite IPv6, o Session pooler (puerto 5432) para IPv4. Descargar el certificado de la base y comprobar TLS con verify-full. No utilizar el usuario de administración en Next.js.

Ejemplo psql, sustituyendo los parámetros por los que muestra Connect:

```bash
export PGHOST='HOST_DEL_DASHBOARD'
export PGPORT=5432
export PGDATABASE=postgres
export PGUSER='USUARIO_DEL_DASHBOARD'
export PGSSLMODE=verify-full
export PGSSLROOTCERT='/ruta/al/certificado.cer'
psql -X -W -c "SELECT current_user, current_setting('server_version'), current_database();"
psql -X -W -c "SELECT rolname, rolcreaterole FROM pg_roles WHERE rolname = current_user;"
psql -X -W -c "SELECT to_regnamespace('rutasvzla');"
```

No almacenar contraseñas en Git ni en el historial del shell. La cuenta administradora de Supabase no es superusuario pleno; validar CREATE ROLE, membresías, propiedad del esquema y pgcrypto en un entorno desechable. El editor SQL no interpreta las órdenes psql como `\ir`.

## 3. Construcción y pruebas

El script database/build.sql ejecuta DROP SCHEMA rutasvzla CASCADE. Ejecutarlo únicamente si se ha confirmado que el proyecto de destino es desechable y no contiene datos que deban conservarse. Las pruebas deben ejecutarse primero sobre PostgreSQL 17 local/CI. No ejecutar el build sobre una base compartida con información. Para el entorno compartido adoptar migraciones incrementales versionadas y respaldos.

Una vez revisado y fusionado el esquema, en una instancia desechable exclusivamente:

```bash
psql -X -W -v ON_ERROR_STOP=1 -f database/build.sql
psql -X -W -v ON_ERROR_STOP=1 -f database/test.sql
```

Verificar el esquema, objetos, roles y resultados. Las dependencias externas pendientes y las rutinas/semillas deben completarse antes de considerar el sistema desplegado.

## 4. Conexión de aplicación

Configurar una contraseña de app_rv de forma interactiva en psql (\password app_rv) tras confirmar la creación de los roles. Configurar también app_rv_auth y app_rv_admin con contraseñas independientes. Usar las tres variables privadas y el certificado CA del perfil remoto descrito en [despliegue](deployment.md). No utilizar prefijo NEXT_PUBLIC_. Usar pool con una sola conexión por transacción y SET LOCAL ROLE conforme al contrato transversal. No exponer el usuario técnico al navegador. No habilitar RLS indiscriminadamente; revisar políticas de lectura con el rol efectivo.

Referencias: [Conectar a PostgreSQL](https://supabase.com/docs/guides/database/connecting-to-postgres), [psql con TLS](https://supabase.com/docs/guides/database/psql), [roles de Supabase](https://supabase.com/docs/guides/database/postgres/roles-superuser), [contrato de seguridad](security.md).

## 5. Programación de RR-91

Habilitar pg_cron únicamente en un entorno aprobado. Verificar versión, base de ejecución, permisos de instalación y del ejecutor, zona horaria y registro de resultados. La función de negocio se prueba sin depender del scheduler. El job tiene un nombre estable y no se duplica al repetir la instalación. No conceder acceso al scheduler a los roles de actor ni a app_rv; no ejecutar como superusuario si basta un rol con privilegios mínimos. La autorización académica no equivale a despliegue ni a verificación en Supabase.

## Integración GitHub

La conexión del repositorio a Supabase no despliega automáticamente database/build.sql: contiene comandos de psql (\\ir), y no es una migración incremental. Antes de activar sincronización de migraciones, definir explícitamente la carpeta de trabajo y un flujo versionado compatible; no apuntar la integración al directorio database/ sin adaptar los scripts. El despliegue inicial de la base vacía se verificará por separado, sin activar sincronización destructiva automática. La aplicación web se construye desde web/Dockerfile, no desde el SQL.
