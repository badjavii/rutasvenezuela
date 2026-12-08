<div align="center">

<img src="assets/rutasvenezuela-logo.svg" alt="RutasVenezuela" width="700">

*Sistema web de gestión de rutas turísticas (UCAB)*

![Database](https://img.shields.io/badge/Database-PostgreSQL-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)
![Status](https://img.shields.io/badge/Status-Release-3ECF8E?style=for-the-badge)

</div>

## Sobre el proyecto

RutasVenezuela es una aplicación web para gestionar territorio, patrimonio, rutas turísticas, movilidad, recorridos, visitantes, incidencias, experiencias y reportes. Se desarrolla como proyecto de la asignatura Sistemas de Bases de Datos de la Universidad Católica Andrés Bello (UCAB).

El núcleo es una base de datos PostgreSQL transaccional (OLTP), desplegada mediante Supabase, que concentra restricciones de integridad, procedimientos almacenados, funciones y triggers. La aplicación sigue una arquitectura web de tres capas lógicas: presentación, aplicación y datos.

**Arquitectura adoptada:** Next.js con App Router y TypeScript reúne las capas de presentación y aplicación en un único proyecto; PostgreSQL en Supabase constituye la capa de datos. La lógica de negocio, las restricciones y la autorización a nivel de datos corresponden al gestor.

**Fecha de la segunda entrega:** 8 de diciembre de 2026.

## Capas de la aplicación

| Capa | Ruta | Responsabilidad |
|---|---|---|
| Frontend / presentación | `web/app/`, `web/components/` | Rutas, páginas y componentes de interfaz |
| Backend / aplicación | `web/server/actions/`, `web/server/repositories/`, `web/server/db/` | Acciones de servidor, repositorios y conexiones PostgreSQL |
| Datos | `database/` | Tablas, restricciones, funciones, procedimientos, triggers, permisos y datos iniciales |

Frontend y backend se ejecutan en un mismo servicio Next.js (`web/`); no hay un servidor API independiente.

## Seguridad

La aplicación separa los roles de actor en PostgreSQL mediante tres cuentas técnicas independientes y transacciones con `SET LOCAL ROLE` y contexto de identidad por cuenta. El navegador no accede al gestor. El [contrato transversal de seguridad](docs/development/security.md) describe la autorización, las sesiones y el RLS selectivo. Consulta los [casos de seguridad](docs/testing/security-cases.csv) y las [convenciones TypeScript](docs/development/typescript-style-guide.md). La validación funcional de los seis actores debe realizarse en cada entorno de defensa.

## Organización del repositorio

```text
rutasvenezuela/
├── assets/                 # Recursos del proyecto
├── database/               # Estructuras, rutinas, triggers, seguridad y semillas
├── web/                    # Next.js: presentación y aplicación
├── specs/                  # SDD: constitución, especificaciones, planes y tareas
├── references/             # Informe académico y contexto externo
├── docs/                   # Guías, trazabilidad y pruebas planificadas
├── scripts/                # Validadores del proyecto
├── .github/                # Plantillas y automatizaciones
├── AGENTS.md               # Instrucciones para agentes de desarrollo
└── README.md
```

## Especificaciones y pruebas

El desarrollo combina SDD (definir qué debe cumplir cada capacidad mediante las plantillas de especificación) y TDD (derivar pruebas verificables antes de implementar).

La primera entrega documenta 103 historias de usuario, 324 criterios de aceptación, 134 restricciones relacionales y 21 interfaces. Consulta la [matriz detallada HU → especificación](docs/requirements/traceability-detailed.csv) para localizar la especificación SDD asociada. Estas referencias se conectan con las especificaciones y el catálogo de pruebas planificadas. El avance real y la evidencia de ejecución se registran en los archivos `tasks.md` de cada capacidad.

La puerta de entrada a toda la documentación es [docs/README.md](docs/README.md). Allí encontrarás las guías [SDD](docs/development/sdd-guide.md) y [TDD](docs/development/tdd-guide.md), la [trazabilidad académica](docs/requirements/traceability.md) y las [fuentes originales](references/README.md).

## Instalación y ejecución (Bash)

Ejecutar todos los comandos desde la raíz del repositorio. Se requiere Git, Python 3 y Docker Engine con Docker Compose v2. No es necesario instalar Node.js ni un servidor PostgreSQL en el sistema anfitrión. La primera compilación requiere Internet.

### 1. Descargar el repositorio

```bash
git clone https://github.com/badjavii/rutasvenezuela.git
cd rutasvenezuela
git switch main
```

### 2. LOCAL — Construir e inicializar toda la base de datos

```bash
python3 scripts/defense.py init
```

Genera `.env.defense` con secretos aleatorios, construye PostgreSQL 17 con pg_cron y pgAudit, inicia el contenedor, carga el esquema, reglas, permisos y datos iniciales y configura los roles técnicos. Si el esquema ya existe, lo conserva; no aplica automáticamente cambios de SQL.

### 3. LOCAL — Levantar únicamente PostgreSQL

Después de inicializar:

```bash
docker compose --env-file .env.defense -p rutasvenezuela-defense up -d --wait db
```

Base: `rutasvenezuela`, host `127.0.0.1`, puerto `55432`. El puerto interno del contenedor es 5432.

### 4. LOCAL — Levantar la aplicación web y PostgreSQL

Después de inicializar:

```bash
docker compose --env-file .env.defense -p rutasvenezuela-defense --profile web up -d --build --wait
```

Abrir [http://localhost:3000/entrar](http://localhost:3000/entrar). Este modo usa exclusivamente PostgreSQL local.

Para arrancar nuevamente sin reconstruir ni descargar imágenes (requiere haber preparado las imágenes y la base previamente):

```bash
python3 scripts/defense.py start web --offline
```

### 5. SUPABASE — Levantar la aplicación web con la base remota

Requiere Internet, la base remota ya aprovisionada, tres credenciales técnicas y el certificado CA del proyecto. Si el archivo privado no existe, crearlo desde la plantilla:

```bash
cp -n .env.supabase.example .env.supabase
chmod 600 .env.supabase
```

Completar `.env.supabase` siguiendo la [guía de despliegue](docs/development/deployment.md#web-local-con-supabase), sin publicar contraseñas. El usuario y el host del Session pooler deben coincidir con el proyecto; codificar las contraseñas en las URL y usar el certificado CA correspondiente. Generar un secreto de sesión independiente.

Validar la configuración:

```bash
docker compose --env-file .env.supabase -f compose.remote.yaml -p rutasvenezuela-remote config --quiet
```

Levantar la web en segundo plano:

```bash
docker compose --env-file .env.supabase -f compose.remote.yaml -p rutasvenezuela-remote up -d --build --wait
```

Abrir [http://localhost:3001/entrar](http://localhost:3001/entrar). Este modo no inicia PostgreSQL local ni reconstruye Supabase. Si las imágenes ya están preparadas, sustituir `--build` por `--no-build --pull never`. La base remota sigue requiriendo Internet.

Los perfiles son independientes y no existe conmutación automática entre bases de datos. Usar perfiles de navegador separados o cerrar sesión al alternar: las cookies no se aíslan por puerto.

### 6. LOCAL — Habilitar el acceso de los actores DEMO

Solo en una base local con datos ficticios. Abrir psql:

```bash
docker compose --env-file .env.defense -p rutasvenezuela-defense exec db psql -X -U postgres -d rutasvenezuela
```

Dentro de psql, introducir una contraseña de ensayo de al menos 12 caracteres en una terminal privada (la entrada puede ser visible):

```sql
\prompt 'Clave DEMO: ' demo_clave
\i /workspace/database/demo-acceso.sql
\unset demo_clave
\unset clave_fijada
\q
```

Visitante: `DEMO-S-V1`. Administrador: `DEMO-S-A`. Utilizar la contraseña DEMO configurada, no las contraseñas técnicas de PostgreSQL. No compartir capturas que muestren secretos.

### 7. LOCAL — Conectar DBeaver Community

Crear una conexión PostgreSQL y configurar:

| Campo | Valor |
|---|---|
| Host | `127.0.0.1` |
| Puerto | `55432` |
| Database | `rutasvenezuela` |
| Usuario | `postgres` (administración local de ensayo) |
| Contraseña | Valor de `RV_DB_PASSWORD` en `.env.defense` |
| SSL | Desactivado para este entorno local de loopback |

Pulsar **Test Connection** y descargar el driver PostgreSQL si se solicita (requiere Internet la primera vez). En el navegador de objetos, expandir la base y el esquema `rutasvzla` para consultar tablas, vistas, funciones y procedimientos. El usuario postgres tiene privilegios administrativos; practicar modificaciones solo sobre la base desechable local. No utilizarlo para la aplicación web.

### 8. LOCAL — Reconstruir toda la base (destructivo)

**Advertencia:** elimina los objetos y datos del esquema local y vuelve a cargarlos. Solo para una base desechable; no ejecutar si se deben conservar los cambios.

```bash
python3 scripts/defense.py rebuild --confirm
```

Volver a configurar las cuentas DEMO y arrancar la web después de reconstruir.

### 9. Estado y parada

Consultar los servicios locales:

```bash
python3 scripts/defense.py status
```

Consultar el servicio remoto:

```bash
docker compose --env-file .env.supabase -f compose.remote.yaml -p rutasvenezuela-remote ps
```

Detener el entorno local conservando los datos:

```bash
python3 scripts/defense.py stop all
```

Detener la aplicación conectada a Supabase:

```bash
docker compose --env-file .env.supabase -f compose.remote.yaml -p rutasvenezuela-remote down
```

No utilizar `down -v` si se desea conservar la base local.

### 10. Pruebas (base local desechable)

```bash
python3 scripts/defense.py test
```

Más información: [defensa local](docs/development/local-defense.md), [despliegue](docs/development/deployment.md), [base de datos](database/README.md). Los archivos reales `.env.defense` y `.env.supabase` son privados y nunca se versionan.

## Colaboración

Las ramas individuales se proponen y revisan mediante pull requests hacia `develop`. La rama `main` se reserva para versiones estables; su promoción exige revisión, validación y un Git tag de versión. Las ramas de trabajo se conservan.

La [guía de Supabase](docs/development/supabase-setup.md) describe el aprovisionamiento del entorno remoto.

Consulta [Git workflow](docs/development/git-workflow.md) para convenciones de ramas, commits, PR, revisiones, integración y versionado. El [registro de ramas](docs/project/branch-ledger.csv) conserva el responsable, estado y PR asociado.

## Integración continua

El workflow [Documentation Quality](.github/workflows/docs-quality.yml) comprueba automáticamente la documentación, el mapa de trazabilidad y la cobertura planificada de SDD/TDD. Se ejecuta sobre pull requests dirigidos a `develop` o `main`.

El workflow [Database](.github/workflows/database.yml) construye el esquema dos veces en PostgreSQL 17 y ejecuta las pruebas SQL. La integración continua incluye también las pruebas y compilación web y la validación del entorno local de defensa.

## Documentación y referencias

- [Guía de implementación](docs/project/implementation-guide.md)
- [Índice de documentación](docs/README.md)
- [Informe original de la primera entrega, sin imágenes](references/first-delivery.md)
- [Repositorio de contexto y referencias externas](references/README.md)
- [Especificaciones SDD](specs/README.md)

## Créditos

Este proyecto está orgullosamente diseñado y desarrollado por el Equipo 2 de la asignatura Sistemas de Bases de Datos de la Universidad Católica Andrés Bello (UCAB), bajo la supervisión de la profesora Marlene Goncalves Da Silva.

| Integrante | Responsabilidades principales |
|---|---|
| Javier Otero | Territorio, patrimonio, hitos, instituciones, incidencias y evaluaciones |
| Sebastián Armas | Movilidad, vías, tramos, rutas, guías y recorridos |
| Valeria Loreto | Actores, visitantes, comercios, experiencias promocionales y credenciales |

Cada integrante desarrolla las funcionalidades de su dominio a través de las capas pertinentes de la aplicación.

## Licencia

Este proyecto se distribuye bajo la GNU General Public License, versión 3 (GPL-3.0). Consulta el archivo [LICENSE](LICENSE) para conocer los términos completos.
