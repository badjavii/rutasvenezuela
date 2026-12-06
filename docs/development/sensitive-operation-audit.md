# Auditoría de operaciones sensibles

Contrato: evento estructurado JSON con fecha UTC, id de correlación generado en el servidor, cuenta lógica y rol verificados (o null), operación interna, frontera y resultado. No incluir SQL crudo, parámetros, filas, formularios, contraseñas, hashes, cookies, tokens, coordenadas ni mensajes de error. Registrar transacciones confirmadas o fallidas fuera del rollback y rechazos previos al gestor de las acciones propias. Sin tabla nueva en el modelo académico. La salida estándar es un mecanismo de aplicación; no equivale a pgAudit ni a almacenamiento duradero. Probar correlación concurrente, resultados y ausencia de secretos. Autenticación real integrada en #94; la auditoría nativa local se configura aparte del esquema académico.

## Implementación

`withAuditScope` usa AsyncLocalStorage y UUID generado por el servidor. `auditTransaction` observa solo el nombre de rutinas internas fn_/sp_ invocadas y registra el resultado tras COMMIT o fallo, sin incluir SQL, parámetros, filas o mensajes. `withActor` y `withAuthentication` aplican esta frontera de forma transversal. Las acciones propias de territorio, patrimonio, instituciones, incidencias, evaluaciones y proximidad registran éxito, rechazo de sesión/rol y fallo; el identificador se conserva durante llamadas anidadas. No se interpreta el COMMIT de una consulta de autenticación como credenciales válidas. Los registros de páginas que deniegan antes de withActor y acciones ajenas no están garantizados. Un fallo de COMMIT no prueba que se revirtió; el evento dice failed, no rolled_back.

La salida JSON se escribe en stdout (docker compose logs web); no se agrega tabla. La cuenta lógica es un identificador interno que también requiere control de acceso y retención. No es un registro inmutable ni durable: pérdida de stdout o proceso puede perder eventos; se requiere colector con acceso limitado, retención y alertas antes de producción. Los fallos de escritura del log no cambian el resultado de una transacción ya confirmada. No audita cambios SQL directos ni accesos externos a Next.js. Pruebas unitarias integradas en #94. La aceptación con login real y la cobertura exhaustiva de rechazos siguen siendo verificaciones independientes.

Commits de pruebas `2b9beb77` e implementación `36b881a7`; RED independiente no observado. Se incorpora la corrección de estilo del #61 y se adaptan pruebas y auditoría a las convenciones de TypeScript. Verificar CI del commit combinado.

La rama original del #62 se conserva por trazabilidad; `security` no es una capa admitida en el workflow. Se sustituye por `javier(feat/application)-sensitive-operation-audit`, preservando todos los commits.

## Auditoría nativa del entorno local

El contenedor PostgreSQL 17 instala `postgresql-17-pgaudit` junto a pg_cron y precarga ambas bibliotecas. `docker/configure-local.sql` crea la extensión antes de activar las clases READ, WRITE, DDL, ROLE y FUNCTION en la base rutasvenezuela, para conexiones nuevas. No se añade dependencia a database/build.sql ni al modelo relacional académico. Al actualizar una instalación local, ejecutar init: Compose reconstruye la imagen si procede y conserva el volumen; no ejecutar rebuild para habilitar la auditoría.

La auditoría nativa identifica usuario técnico, base, fecha, PID, clase, comando y, cuando pgAudit lo ofrece, tipo y nombre del objeto. Complementa el evento de aplicación que atribuye cuenta lógica, rol y resultado. No demuestra por sí sola COMMIT ni identifica automáticamente a la persona final. No se habilita el texto SQL ni parámetros en pgAudit, ni log_statement ordinario; se limita el registro de sentencias de error y sus parámetros. Los propios mensajes de error del gestor y nombres de objetos aún pueden contener datos sensibles: restringir acceso y evitar datos reales en la demo. No afirmar ausencia universal de secretos.

Compose usa el driver local, cinco archivos de 10 MB por servicio (50 MB nominales antes de compresión, rotación por tamaño, no plazo fijo). Los registros permanecen al detener/reiniciar el mismo contenedor, pero pueden perderse al recrearlo o con down. Solo administradores del host/Docker deben acceder: los roles web no acceden al log. No dar acceso al socket Docker a usuarios de aplicación. No es una bitácora inmutable, ni respaldo ni retención reglamentaria. Un colector separado, cifrado y control de retención temporal quedan para un despliegue real.

Validación local: `python3 scripts/defense.py init`, luego `python3 scripts/verify-local-audit.py`. El smoke verifica clases, configuración, operaciones READ/WRITE/ROLE con rollback, ausencia de un literal sintético y rotación de ambos servicios; no imprime los logs. También se ejecuta en CI del stack de defensa. Consultar localmente `python3 scripts/defense.py logs db` y `python3 scripts/defense.py logs web`; no publicar registros completos.

Supabase: no se altera la instancia remota. Su configuración y acceso a registros dependen del servicio administrado; no trasladar automáticamente los parámetros de Docker. Validar extensión, permisos y retención del proyecto antes de activar.

Referencias: [pgAudit](https://github.com/pgaudit/pgaudit), [driver local Docker](https://docs.docker.com/engine/logging/drivers/local/).
