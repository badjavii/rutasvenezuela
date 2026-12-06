-- ============================================================
/**
 * @file database/build.sql
 * @brief Orquesta la construcción de PostgreSQL en las fases 00 a 05.
 * @spec SDD-SEG
 * @dependencies psql, PostgreSQL 16 o posterior y los archivos incluidos.
 * @param load_demo_data Variable de psql; true por defecto, false omite fase 05.
 * @pre Conexión administrativa autorizada, no una cuenta técnica de Next.js.
 * @details UTF-8 y ON_ERROR_STOP; las inclusiones relativas respetan el orden
 * de esquema, tablas, claves, reglas, seguridad y datos. La construcción
 * participa en una sola transacción; las restricciones diferidas se
 * comprueban antes de confirmar.
 * @warning Reconstrucción destructiva: elimina rutasvzla y sus datos al
 * confirmar. No constituye una migración incremental de Supabase.
 * @post Si COMMIT tiene éxito, el esquema está construido. Los secretos
 * técnicos y la instalación de pg_cron se gestionan por separado.
 */
-- ============================================================

-- build.sql
-- Construye la base de RutasVenezuela desde cero:
--   psql "$ADMIN_DATABASE_URL" -f database/build.sql
-- Todo corre en una sola transacción: si algo falla, la base queda como estaba.

-- Los scripts están en UTF-8. Sin esta línea, psql en Windows puede leerlos con la
-- codificación de la consola y guardar mal las tildes de los CHECK ('caminería').
\encoding UTF8
\set ON_ERROR_STOP on

BEGIN;

-- Solo se muestran advertencias y errores, no los avisos de «ya existe».
SET LOCAL client_min_messages = warning;

\ir 00_esquema.sql

-- Desde aquí los objetos se crean como rv_owner, dentro de rutasvzla.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, public, extensions;

-- 1. Tablas, sin claves foráneas (el orden no importa).
\ir 01_tablas/actores-comercios.sql
\ir 01_tablas/actores-identidades.sql
\ir 01_tablas/inicio-sesion.sql
\ir 01_tablas/credenciales-gestion.sql
\ir 01_tablas/evaluaciones-publicacion.sql
\ir 01_tablas/guias-contrataciones.sql
\ir 01_tablas/incidencias-gestion.sql
\ir 01_tablas/instituciones-entes.sql
\ir 01_tablas/movilidad-paradas.sql
\ir 01_tablas/movilidad-vias-y-tramos.sql
\ir 01_tablas/patrimonio-anclajes-3d.sql
\ir 01_tablas/patrimonio-eventos.sql
\ir 01_tablas/patrimonio-hitos.sql
\ir 01_tablas/promociones-experiencias.sql
\ir 01_tablas/rutas-gestion.sql
\ir 01_tablas/rutas-recorridos.sql
\ir 01_tablas/territorio-catalogo.sql

-- 2. Claves foráneas, cuando ya existen todas las tablas.
\ir 02_claves/actores-comercios.sql
\ir 02_claves/actores-identidades.sql
\ir 02_claves/inicio-sesion.sql
\ir 02_claves/credenciales-gestion.sql
\ir 02_claves/evaluaciones-publicacion.sql
\ir 02_claves/guias-contrataciones.sql
\ir 02_claves/incidencias-gestion.sql
\ir 02_claves/instituciones-entes.sql
\ir 02_claves/movilidad-paradas.sql
\ir 02_claves/movilidad-vias-y-tramos.sql
\ir 02_claves/patrimonio-anclajes-3d.sql
\ir 02_claves/patrimonio-eventos.sql
\ir 02_claves/patrimonio-hitos.sql
\ir 02_claves/promociones-experiencias.sql
\ir 02_claves/rutas-gestion.sql
\ir 02_claves/rutas-recorridos.sql
\ir 02_claves/territorio-catalogo.sql

-- 3. Reglas: triggers, funciones y procedimientos, cuando ya existen las claves.
\ir 03_reglas/actores-comercios.sql
\ir 03_reglas/actores-identidades.sql
\ir 03_reglas/visitantes-administracion.sql
\ir 03_reglas/comercios-administracion.sql
\ir 03_reglas/inicio-sesion.sql
\ir 03_reglas/credenciales-gestion.sql
\ir 03_reglas/evaluaciones-publicacion.sql
\ir 03_reglas/guias-contrataciones.sql
\ir 03_reglas/incidencias-gestion.sql
\ir 03_reglas/instituciones-entes.sql
\ir 03_reglas/funcionarios-administracion.sql
\ir 03_reglas/movilidad-paradas.sql
\ir 03_reglas/movilidad-vias-y-tramos.sql
\ir 03_reglas/movilidad-servicios-y-transbordos.sql
\ir 03_reglas/patrimonio-anclajes-3d.sql
\ir 03_reglas/patrimonio-eventos.sql
\ir 03_reglas/patrimonio-hitos.sql
\ir 03_reglas/promociones-experiencias.sql
\ir 03_reglas/reportes-promociones.sql
\ir 03_reglas/evaluaciones-consulta.sql
\ir 03_reglas/rutas-gestion.sql
\ir 03_reglas/rutas-recorridos.sql
\ir 03_reglas/rutas-tiempos-y-desvios.sql
\ir 03_reglas/territorio-catalogo.sql
\ir 03_reglas/reportes-conservacion.sql
\ir 03_reglas/reportes-seguridad-rutas.sql
\ir 03_reglas/reportes-afluencia.sql

-- 4. Privilegios explícitos por capacidad.
\ir 04_seguridad/credenciales-gestion.sql
\ir 04_seguridad/territorio-catalogo.sql
\ir 04_seguridad/evaluaciones-consulta.sql
\ir 04_seguridad/inicio-sesion.sql
\ir 04_seguridad/visitantes-administracion.sql
\ir 04_seguridad/comercios-administracion.sql
\ir 04_seguridad/patrimonio-eventos.sql
\ir 04_seguridad/guias-contrataciones.sql
\ir 04_seguridad/patrimonio-hitos.sql
\ir 04_seguridad/patrimonio-anclajes-3d.sql
\ir 04_seguridad/instituciones-entes.sql
\ir 04_seguridad/funcionarios-administracion.sql
\ir 04_seguridad/movilidad-paradas.sql
\ir 04_seguridad/promociones-experiencias.sql
\ir 04_seguridad/reportes-promociones.sql
\ir 04_seguridad/movilidad-vias-y-tramos.sql
\ir 04_seguridad/rutas-gestion.sql
\ir 04_seguridad/movilidad-servicios-y-transbordos.sql
\ir 04_seguridad/incidencias-gestion.sql
\ir 04_seguridad/evaluaciones-publicacion.sql
\ir 04_seguridad/reportes-conservacion.sql
\ir 04_seguridad/reportes-seguridad-rutas.sql
\ir 04_seguridad/rutas-recorridos.sql
\ir 04_seguridad/rutas-tiempos-y-desvios.sql
\ir 04_seguridad/reportes-afluencia.sql
\ir 04_seguridad/rls-selectivo.sql

-- 5. Datos iniciales de demostración. Las capacidades deben respetar este orden.
-- Por defecto se cargan; usar -v load_demo_data=false para una base vacía de pruebas.
\if :{?load_demo_data}
\else
\set load_demo_data true
\endif
\if :load_demo_data
\ir 05_datos/territorio-catalogo.sql
\ir 05_datos/patrimonio-hitos.sql
\ir 05_datos/patrimonio-anclajes-3d.sql
\ir 05_datos/patrimonio-eventos.sql
-- Movilidad y rutas de Sebastián, antes de los recorridos de apoyo.
\ir 05_datos/movilidad-vias-y-tramos.sql
\ir 05_datos/movilidad-paradas.sql
\ir 05_datos/demo-dependencias-sebastian.sql
\ir 05_datos/rutas-gestion.sql
\ir 05_datos/guias-contrataciones.sql
\ir 05_datos/rutas-recorridos.sql
\ir 05_datos/instituciones-entes.sql
\ir 05_datos/actores-v18.sql
-- Fixtures de apoyo, antes de operaciones propias dependientes.
\ir 05_datos/demo-dependencias-javier.sql
\ir 05_datos/incidencias-gestion.sql
\ir 05_datos/movilidad-servicios-y-transbordos.sql
\ir 05_datos/evaluaciones-publicacion.sql
\ir 05_datos/credenciales-gestion.sql
\ir 05_datos/reportes-promociones.sql
\endif

COMMIT;
