-- ============================================================
/**
 * @file database/test.sql
 *
 * @brief Orquesta las pruebas SQL de RutasVenezuela y las
 * comprobaciones opcionales de datos persistentes.
 *
 * @spec SDD-SEG
 *
 * @param load_demo_data Variable booleana de psql. Si no existe, toma
 * true; false omite los cuatro scripts de datos persistentes. Debe
 * corresponder al modo utilizado en build.sql.
 *
 * @dependencies psql, esquema y roles construidos mediante
 * database/build.sql y archivos de tests/ con sus fixtures.
 *
 * @pre Usar una conexión administrativa autorizada sobre una instancia
 * desechable ya construida. Debe poder asumir los roles necesarios y
 * ejecutar los cambios de SESSION AUTHORIZATION exigidos por las
 * pruebas. Mantener habilitadas las aserciones PL/pgSQL.
 *
 * @test Ejecuta 47 scripts SQL en el orden indicado, 43 obligatorios y
 * cuatro condicionales.
 *
 * @scenario Comprueba el contrato del esquema, estructuras,
 * restricciones, rutinas de negocio, identidad, privilegios, RLS y
 * datos de demostración cuando corresponde.
 *
 * @expected Cada archivo termina sin errores no controlados; los
 * rechazos previstos se capturan en los respectivos manejadores.
 * ON_ERROR_STOP detiene el cliente ante el primer fallo.
 *
 * @details Uso desde la raíz del repositorio: psql
 * "$ADMIN_DATABASE_URL" -f database/test.sql. Las inclusiones ir
 * resuelven rutas respecto al archivo que contiene el metacomando. Los
 * fixtures se incluyen desde sus consumidores, no se ejecutan
 * directamente como suites.
 *
 * @security Los logins de aplicación no son instaladores ni ejecutores
 * de la suite. Los cambios de rol y contexto se realizan en los scripts
 * de prueba; no equivalen a conexiones independientes de los pools de
 * Next.js.
 *
 * @transaction No se abre una transacción global: cada prueba
 * administra sus propias transacciones. renombrar-municipio.sql
 * confirma el fixture, revierte el renombrado y confirma su eliminación
 * en otra transacción. Los ROLLBACK no recuperan los valores consumidos
 * de secuencias ni limpian necesariamente las variables del cliente.
 *
 * @warning Ejecutar únicamente en una base de pruebas autorizada. Si el
 * ensayo de renombrado falla entre sus COMMIT, puede dejar registros
 * persistentes. No envolver toda la suite en una transacción adicional.
 *
 * @note No sustituye la prueba de concurrencia con conexiones
 * independientes, ni verifica por sí sola cookies, TLS, pools o el
 * scheduler pg_cron de un despliegue real.
 *
 * @post Una ejecución sin errores completa las comprobaciones
 * seleccionadas. No se garantiza una base idéntica en todos sus estados
 * internos ni una limpieza completa tras un fallo.
 *
 * @see database/build.sql
 *
 * @see database/tests/renombrar-municipio.sql
 *
 * @see tests/integration/database/concurrencia.py
 *
 * @see docs/development/sql-documentation.md
 *
 * @see docs/development/security.md
 */
-- ============================================================


/**
 * @brief Establecer la codificación UTF-8 del cliente.
 *
 * @details Conserva tildes y otros caracteres de datos, dominios y
 * diagnósticos de las pruebas.
 */
\encoding UTF8

/**
 * @brief Detener psql ante un error no controlado.
 *
 * @details No interrumpe los casos negativos cuyas excepciones captura
 * PL/pgSQL; un fallo no capturado evita seguir con las inclusiones
 * posteriores.
 */
\set ON_ERROR_STOP on

/**
 * @brief Verificar el aprovisionamiento base.
 *
 * @test Propiedad del esquema, roles, extensión criptográfica y
 * privilegios predeterminados.
 *
 * @see database/tests/00_esquema.sql
 */
\ir tests/00_esquema.sql

/**
 * @brief Ejecutar las primeras pruebas estructurales y de negocio.
 *
 * @details Se conserva el orden original de catálogo, movilidad, rutas,
 * experiencias, recorridos y guías. Cada archivo prepara y comprueba su
 * escenario.
 */
\ir tests/territorio-catalogo.sql
\ir tests/movilidad-vias-y-tramos.sql
\ir tests/movilidad-paradas.sql
\ir tests/rutas-gestion.sql
\ir tests/promociones-experiencias-rutinas.sql
\ir tests/rutas-recorridos.sql
\ir tests/guias-contrataciones.sql

/**
 * @brief Ejecutar la regresión del renombrado municipal.
 *
 * @warning Esta prueba utiliza COMMIT para preparar y limpiar datos; un
 * fallo intermedio puede dejar el fixture confirmado.
 *
 * @see database/tests/renombrar-municipio.sql
 */
\ir tests/renombrar-municipio.sql

/**
 * @brief Comprobar patrimonio, identidad, credenciales e incidencias.
 *
 * @details Incluye estructuras, contratos, regresiones y operaciones de
 * los actores en el orden existente.
 */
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

/**
 * @brief Comprobar seguridad transversal e inicio de sesión.
 *
 * @details Contrasta reglas bajo roles funcionales, identidad
 * transaccional y autenticación SQL.
 */
\ir tests/reglas-seguridad.sql
\ir tests/identidad-transaccional.sql
\ir tests/inicio-sesion.sql

/**
 * @brief Ejecutar las rutinas de territorio, instituciones,
 * funcionarios y guías.
 *
 * @details Los casos ejercitan contratos de gestión y rechazos bajo los
 * roles correspondientes.
 */
\ir tests/territorio-eventos-rutinas.sql
\ir tests/instituciones-rutinas.sql
\ir tests/funcionarios-administracion.sql
\ir tests/guias-contrataciones-rutinas.sql

/**
 * @brief Ejecutar las rutinas de movilidad, patrimonio y recorridos.
 *
 * @details Incluye gestión de vías, tiempos y desvíos, paradas, rutas,
 * patrimonio, transbordos y operaciones de actores.
 */
\ir tests/movilidad-vias-y-tramos-rutinas.sql
\ir tests/rutas-tiempos-y-desvios-rutinas.sql
\ir tests/movilidad-paradas-rutinas.sql
\ir tests/rutas-gestion-rutinas.sql
\ir tests/patrimonio-rutinas.sql
\ir tests/movilidad-servicios-y-transbordos-rutinas.sql
\ir tests/operaciones-visitante-institucion.sql
\ir tests/rutas-recorridos-rutinas.sql
\ir tests/reportes-afluencia-rutinas.sql

/**
 * @brief Completar las pruebas de promociones y administración de
 * actores.
 *
 * @details Verifica relaciones de experiencias, administración de
 * visitantes y comercios, y agregados de desempeño.
 */
\ir tests/promociones-experiencias.sql
\ir tests/visitantes-administracion.sql
\ir tests/comercios-administracion.sql
\ir tests/reportes-promociones.sql

/**
 * @brief Establecer el valor predeterminado de load_demo_data.
 *
 * @details Solo se asigna true si la variable no existe. No se
 * inspecciona automáticamente si la fase 05 fue cargada.
 */
\if :{?load_demo_data}
\else
\set load_demo_data true
\endif

/**
 * @brief Ejecutar las cuatro comprobaciones de datos persistentes si
 * están habilitadas.
 *
 * @scenario La construcción incluye los datos de demostración.
 *
 * @expected Catálogo, actores, movilidad y credenciales satisfacen las
 * comprobaciones de sus scripts.
 *
 * @note Con load_demo_data=false se omite únicamente este grupo.
 */
\if :load_demo_data
\ir tests/datos-demostracion.sql
\ir tests/datos-actores-v18.sql
\ir tests/datos-movilidad-rutas.sql
\ir tests/datos-credenciales.sql
\endif

/**
 * @brief Ejecutar las comprobaciones finales obligatorias.
 *
 * @test Recursos 3D cercanos, aislamiento territorial con RLS selectivo
 * y separación de las cuentas técnicas.
 *
 * @details Se ejecutan con ambos valores de load_demo_data.
 */
\ir tests/recursos-3d-cercanos.sql
\ir tests/rls-selectivo.sql
\ir tests/cuentas-tecnicas.sql