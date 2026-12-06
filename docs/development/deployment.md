# Despliegue y entornos de defensa

## Contrato

Una aplicación Next.js, dos destinos de PostgreSQL 17. Las tres cuentas técnicas se mantienen separadas. No hay fallback: un fallo remoto no cambia silenciosamente a local. El destino se fija al arrancar el proceso; reiniciar al cambiar perfil. Los datos y sesiones de ambas bases son independientes.

| Escenario | Comando o configuración | Base |
|---|---|---|
| Base local sin web | `python3 scripts/defense.py init` | PostgreSQL Docker 17 |
| Web y base locales | `python3 scripts/defense.py start web` | Contenedor db |
| Web local y base remota | Compose remoto (abajo) | Supabase |
| Web alojada y base remota | Imagen web standalone y variables del hosting | Supabase |

## Local / sin conexión

Desde la raíz:

```bash
python3 scripts/defense.py init
python3 scripts/defense.py start web
python3 scripts/defense.py test
python3 scripts/defense.py status
```

Se crea .env.defense con secretos aleatorios y permisos 0600. Web en http://localhost:3000, PostgreSQL en localhost:55432, base rutasvenezuela. Dentro de Compose el host es db:5432; fuera de Docker es localhost:55432. No confundir ambos. Configurar cuentas DEMO siguiendo [defensa local](local-defense.md). La primera preparación requiere red para descargar imágenes y dependencias; antes de salir de casa ensayar:

```bash
python3 scripts/defense.py stop all
python3 scripts/defense.py start web --offline
```

No se descarga ni reconstruye en ese arranque. No ejecutar rebuild sobre datos que se quieran conservar. init conserva el esquema existente y no aplica automáticamente cambios de SQL.

## Web local con Supabase

Una vez aprovisionadas las tres cuentas y descargado el certificado del dashboard:

```bash
cp .env.supabase.example .env.supabase
chmod 600 .env.supabase
```

Editar valores sin enviarlos al repositorio. En las URLs usar contraseñas percent-encoded, host exacto de Connect y puerto 5432 (Session pooler); el usuario lleva el sufijo .PROJECT_REF. La conexión directa IPv6 usa db.PROJECT_REF.supabase.co y el usuario sin sufijo. Los tres endpoints deben coincidir. No usar el puerto 6543 ni sslmode en URL: el controlador configura TLS con CA y verificación obligatoria. Para RV_DB_CA_PEM copiar el PEM descargado usando \\n entre líneas (o multilinea admitida por Compose). Generar RV_SESSION_SECRET aleatorio con `openssl rand -hex 32`. No usar el secreto local en remoto.

```bash
docker compose --env-file .env.supabase -f compose.remote.yaml -p rutasvenezuela-remote up -d --build --wait
docker compose --env-file .env.supabase -f compose.remote.yaml -p rutasvenezuela-remote logs --tail 100 web
docker compose --env-file .env.supabase -f compose.remote.yaml -p rutasvenezuela-remote down
```

Web en http://localhost:3001. Este Compose no inicia DB local. El HTTP smoke no verifica login remoto: probar los seis actores tras el despliegue. Las cookies no se aíslan por puerto: usar perfiles de navegador separados, o cerrar sesión antes de alternar.

## Node.js nativo (desarrollo opcional)

En web/ ejecutar npm ci. Copiar .env.example a .env.local y completar los valores técnicos desde .env.defense; el destino local usa localhost:55432. Para trabajar con Supabase, sustituir ese archivo por las variables del perfil remoto, conservando una copia privada del anterior. Ejecutar npm run dev. Reiniciar Next.js cada vez que cambie el perfil; no copiar secretos a archivos públicos. npm run test:db se reserva a una base local desechable.

## Servidor web remoto

Construir desde web/ o seleccionar web/Dockerfile en el proveedor de contenedores. Usar un servicio persistente Node/Docker, no export estático. La imagen standalone funciona sin instalar npm en runtime y corre como usuario node. Configurar las mismas variables remotas en el gestor de secretos del hosting, con su propio RV_SESSION_SECRET. Exponer el puerto interno 3000 detrás de HTTPS; no publicar el puerto PostgreSQL ni compartir el usuario postgres con Next.js. No incorporar .env al build.

```bash
docker build -t rutasvenezuela-web:local ./web
docker run -d --name rutasvenezuela-web --env-file .env.supabase -p 127.0.0.1:3000:3000 rutasvenezuela-web:local
```

En servidor propio añadir proxy HTTPS y configurar dominio. No se ha elegido ni contratado un proveedor. Para defensa, usar una sola instancia web: máximo 5+2+2 conexiones por proceso, además de conexiones de administración y plataforma.

## Herramientas de administración en Omarchy

Usar DBeaver Community como cliente visual (PostgreSQL, editor SQL, objetos, ERD) y psql como terminal nativa. PostgreSQL no utiliza SQL*Plus, que corresponde a Oracle. Docker mantiene el servidor 17 igual que Supabase y CI, evitando un segundo servidor nativo. Arch puede ofrecer un cliente psql de versión más reciente; consultar pacman -Si postgresql-libs. Para pg_dump/pg_restore compatibles con 17, ejecutar los binarios del contenedor PostgreSQL. Instalar paquetes mediante una actualización completa de Arch cuando sea conveniente; no hacer pacman -Sy aislado.

Conexión local: localhost, 55432, rutasvenezuela, postgres solo para administración; contraseña RV_DB_PASSWORD en .env.defense. Crear conexiones de prueba separadas para cada login técnico. Conexión remota: host de Session pooler, 5432, postgres, usuario técnico.PROJECT_REF, SSL verify-full con CA; el administrador remoto se usa solo para instalación y diagnóstico. Nunca guardar contraseñas en archivos versionados.

Referencias: [Next.js standalone](https://nextjs.org/docs/app/api-reference/config/next-config-js/output), [conexiones Supabase](https://supabase.com/docs/guides/database/connecting-to-postgres), [DBeaver](https://dbeaver.io/download/).

## Comprobaciones previas al ensayo

- Desde cada conexión técnica remota, consultar `SELECT session_user, current_user, current_database();` y verificar el rol correcto; repetir con el rol efectivo dentro de una transacción. Comprobar TLS en cliente con verify-full y el tramo del pooler al gestor con SSL Enforcement y `pg_stat_ssl`.
- Confirmar que la cuenta funcional no puede asumir rol_administrador, y que la cuenta de autenticación no puede leer tablas.
- Probar login y cierre por dispositivo, las seis identidades, RLS y el flujo reserva/canje/RP-2. Una respuesta HTTP 200 solo acredita disponibilidad de Next.js.
- Verificar que las conexiones de la aplicación no se han aprovisionado con postgres. Para respaldo y restauración utilizar una base independiente, no sobrescribir la base de defensa.
