-- ============================================================
/**
 * @file database/test.sql
 * @brief Orquesta los scripts de pruebas SQL y las comprobaciones de datos.
 * @spec SDD-SEG
 * @param load_demo_data Variable psql que habilita pruebas de datos persistentes;
 * debe coincidir con la utilizada en build.sql (true por defecto).
 * @pre Ejecutar mediante psql sobre una instancia de pruebas construida.
 * Las pruebas que usan SET SESSION AUTHORIZATION requieren privilegios
 * suficientes; no utilizar las cuentas técnicas de la aplicación.
 * @details ON_ERROR_STOP detiene la ejecución ante el primer error no
 * controlado. Cada script establece su propio contexto y transacción.
 * @note La suite no sustituye las pruebas de concurrencia con conexiones
 * independientes ni los ensayos de TLS y pg_cron en un entorno real.
 * @warning No ejecutar pruebas de escritura sobre una base compartida.
 */
-- ============================================================

-- Corre todas las pruebas SQL. Se ejecuta después de build.sql:
--   psql "$ADMIN_DATABASE_URL" -f database/test.sql
-- Se detiene en la primera prueba que falla.

-- Los scripts están en UTF-8. Sin esta línea, psql en Windows puede leerlos con la
-- codificación de la consola y guardar mal las tildes de los CHECK ('caminería').
\encoding UTF8
\set ON_ERROR_STOP on

\ir tests/00_esquema.sql
\ir tests/territorio-catalogo.sql
\ir tests/movilidad-vias-y-tramos.sql
\ir tests/movilidad-paradas.sql
\ir tests/rutas-gestion.sql
\ir tests/promociones-experiencias-rutinas.sql
\ir tests/rutas-recorridos.sql
\ir tests/guias-contrataciones.sql
\ir tests/renombrar-municipio.sql
\ir tests/patrimonio-hitos.sql
\ir tests/patrimonio-eventos.sql
\ir tests/territorio-patrimonio-estructuras.sql
\ir tests/territorio-patrimonio-contrato.sql
\ir tests/territorio-patrimonio-regresiones.sql
\ir tests/actores-identidades.sql
\ir tests/actores-comercios.sql
\ir tests/evaluaciones-consulta.sql
\ir tests/credenciales-gestion.sql
\ir tests/canje-credencial.sql
\ir tests/incidencias-gestion.sql
\ir tests/reglas-seguridad.sql
\ir tests/identidad-transaccional.sql
\ir tests/inicio-sesion.sql

\ir tests/territorio-eventos-rutinas.sql
\ir tests/instituciones-rutinas.sql
\ir tests/funcionarios-administracion.sql
\ir tests/guias-contrataciones-rutinas.sql

\ir tests/movilidad-vias-y-tramos-rutinas.sql
\ir tests/rutas-tiempos-y-desvios-rutinas.sql
\ir tests/movilidad-paradas-rutinas.sql
\ir tests/rutas-gestion-rutinas.sql
\ir tests/patrimonio-rutinas.sql
\ir tests/movilidad-servicios-y-transbordos-rutinas.sql
\ir tests/operaciones-visitante-institucion.sql
\ir tests/rutas-recorridos-rutinas.sql
\ir tests/reportes-afluencia-rutinas.sql
\ir tests/promociones-experiencias.sql
\ir tests/visitantes-administracion.sql
\ir tests/comercios-administracion.sql
\ir tests/reportes-promociones.sql

-- Prueba de datos persistentes, solo si el build los cargó.
-- @scenario Validación de datos de demostración: se omite si no se cargaron.
\if :{?load_demo_data}
\else
\set load_demo_data true
\endif
\if :load_demo_data
\ir tests/datos-demostracion.sql
\ir tests/datos-actores-v18.sql
\ir tests/datos-movilidad-rutas.sql
\ir tests/datos-credenciales.sql
\endif
\ir tests/recursos-3d-cercanos.sql
\ir tests/rls-selectivo.sql
\ir tests/cuentas-tecnicas.sql
