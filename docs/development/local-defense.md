# Entorno local para la defensa

Docker Compose + Python 3, sin librerías Python adicionales. PostgreSQL 17 y Node 24. No necesita acceso a Supabase una vez descargadas las imágenes/dependencias. Next.js contiene presentación y aplicación en un solo servicio web; no es posible encenderlas por separado sin cambiar la arquitectura. Sí se pueden iniciar o detener la base y la aplicación web por separado (parar DB para también web).

```bash
python3 scripts/defense.py init
python3 scripts/defense.py start web
python3 scripts/defense.py status
python3 scripts/defense.py test
python3 scripts/defense.py stop web
python3 scripts/defense.py start db
python3 scripts/defense.py down
```

Windows: sustituir python3 por py -3. Requiere Docker Engine/Desktop con Compose v2. DB en localhost:55432 y web en http://localhost:3000. Los puertos pueden ajustarse en .env.defense; no se publica en la red. El primer init genera secretos locales aleatorios, construye build.sql (tablas, FK, reglas y permisos enumerados) y configura contraseña técnica y pg_cron. En sucesivos init conserva el esquema. No se ejecuta contra Supabase ni se usa una URL remota. El entorno local no pretende simular TLS de producción; loopback y red privada, SCRAM para TCP. No subir .env.defense.

La reconstrucción explícita borra el esquema de datos y se solicita con:

```bash
python3 scripts/defense.py rebuild --confirm
```

down conserva el volumen. No utilizar rebuild con datos que deban preservarse. El script de RR-91 se instala tras el build, no en él; las pruebas SQL no requieren scheduler. El stack utiliza tres cuentas y secretos independientes (app_rv, app_rv_auth, app_rv_admin). init conserva los secretos existentes y añade los nuevos. Un esquema antiguo requiere actualización explícita; no se reconstruye automáticamente. start web rechaza una base sin los nuevos roles. En una base desechable puede usarse rebuild --confirm; no usar con datos que deban conservarse. Los datos de demostración se cargan en la fase 05 del build según su configuración. El login real y los módulos funcionales están integrados. La aceptación completa de la defensa requiere comprobar los seis actores y los recorridos de negocio.

Referencia: [Docker Compose startup order](https://docs.docker.com/compose/how-tos/startup-order/).

## Cuentas de demostración

Después de construir una base local desechable con datos DEMO, ejecutar `database/demo-acceso.sql` como administrador de esa base, con la variable psql `demo_clave` (mínimo 12 caracteres). No usar en producción ni guardar la contraseña en Git. En Docker se puede abrir psql mediante `docker compose --env-file .env.defense -p rutasvenezuela-defense exec db psql -U postgres -d rutasvenezuela` y ejecutar `\prompt 'Contraseña DEMO: ' demo_clave` seguido de `\i /workspace/database/demo-acceso.sql`. El administrador `DEMO-S-A` permite entrar en V18. El guía debe proporcionar RTN y código de licencia, además de contraseña. Consultar las claves naturales en los scripts de datos; no compartir secretos técnicos.

## Auditoría local

`init` reconstruye la imagen de DB si es necesario, sin eliminar el volumen existente, y habilita pgAudit después de crear la extensión. Para validar:

```bash
python3 scripts/defense.py init
python3 scripts/verify-local-audit.py
python3 scripts/defense.py logs db
python3 scripts/defense.py logs web
```

Los logs de ambos servicios tienen rotación por tamaño (5 archivos de 10 MB por contenedor), no retención temporal garantizada. `down` o recrear contenedores puede eliminar el historial. No compartir logs sin revisión. Véase [auditoría de operaciones sensibles](sensitive-operation-audit.md).

## Entornos independientes de defensa

Ver [despliegue y perfiles](deployment.md) para usar la aplicación local con Supabase, desplegar la misma imagen web en un servidor y preparar un arranque sin Internet. Tras construir y probar ambas imágenes, `python3 scripts/defense.py start web --offline` no solicita descargas ni reconstrucciones.
