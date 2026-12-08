-- ============================================================
/**
 * @file database/build.sql
 *
 * @brief Orquesta la reconstrucción integral de PostgreSQL en las fases
 * 00 a 05.
 *
 * @spec SDD-SEG
 *
 * @param load_demo_data Variable de psql. Si no existe, se establece en
 * true; false omite las inclusiones de 05_datos.
 *
 * @dependencies psql, PostgreSQL 16 o posterior, pgcrypto y los
 * archivos SQL incluidos mediante rutas relativas.
 *
 * @pre Conexión administrativa autorizada y destino aprobado para
 * reconstrucción. Verificar permisos para crear roles, administrar
 * membresías, instalar o trasladar pgcrypto y adoptar rv_owner. En
 * Supabase se debe verificar la autoridad efectiva del administrador
 * gestionado.
 *
 * @details Ejecutar mediante psql con la URL administrativa, por
 * ejemplo:
 * psql "$ADMIN_DATABASE_URL" -f database/build.sql
 * El cliente interpreta los metacomandos y las inclusiones. El orden
 * instala esquema, 17 archivos de tablas, 17 de claves, 27 de reglas,
 * 26 de seguridad y, opcionalmente, 18 de datos.
 *
 * @security La fase 00 se ejecuta bajo el instalador. La creación
 * ordinaria de objetos continúa bajo rv_owner; rls-selectivo.sql
 * administra los cambios de propiedad necesarios para rv_reader y
 * restablece el rol de construcción. No se configuran contraseñas
 * técnicas ni se instala la tarea RR-91 en este archivo.
 *
 * @transaction Una transacción explícita contiene la construcción.
 * ON_ERROR_STOP detiene el script ante errores; COMMIT comprueba las
 * restricciones diferidas pendientes. Si psql termina con error antes
 * de confirmar, la conexión se cierra y los cambios transaccionales se
 * revierten.
 *
 * @warning La inclusión de 00_esquema.sql elimina rutasvzla CASCADE. No
 * es una migración incremental ni un script de actualización sobre
 * datos que deban conservarse. Requiere un destino autorizado.
 *
 * @post Si COMMIT concluye correctamente, quedan instaladas las
 * estructuras, reglas, permisos y, si se habilitó, los datos de
 * demostración. La suite de pruebas, las credenciales técnicas y
 * pg_cron se gestionan aparte.
 *
 * @see database/00_esquema.sql
 *
 * @see database/test.sql
 *
 * @see database/demo-acceso.sql
 *
 * @see database/jobs/incidencias-vencimientos.sql
 *
 * @see docs/development/deployment.md
 *
 * @see docs/development/supabase-setup.md
 */
-- ============================================================


/**
 * @brief Establecer UTF-8 para la conexión de psql.
 *
 * @details Conserva los caracteres acentuados de datos, dominios y
 * mensajes de error, incluso cuando la consola del sistema utilice otra
 * codificación.
 */
\encoding UTF8

/**
 * @brief Detener el cliente ante el primer error.
 *
 * @details ON_ERROR_STOP evita continuar con inclusiones posteriores o
 * presentar como satisfactoria una construcción que falló. Es una
 * variable de psql, no una opción SQL del servidor.
 */
\set ON_ERROR_STOP on

/**
 * @brief Abrir la transacción de construcción.
 *
 * @details Incluye el aprovisionamiento, DDL, privilegios y datos. Los
 * errores previos a COMMIT impiden confirmar el conjunto.
 */
BEGIN;

/**
 * @brief Reducir los mensajes del servidor durante la construcción.
 *
 * @details Se conservan advertencias y errores; se omiten mensajes de
 * nivel inferior como NOTICE. LOCAL limita el ajuste a la transacción.
 */
SET LOCAL client_min_messages = warning;

/**
 * @brief Ejecutar la fase 00 de aprovisionamiento.
 *
 * @details Prepara roles, extensión, esquema y privilegios base. psql
 * resuelve la ruta respecto al archivo que contiene la inclusión.
 *
 * @warning La fase elimina el esquema anterior mediante DROP SCHEMA
 * CASCADE.
 */
\ir 00_esquema.sql

/**
 * @brief Adoptar el propietario de las estructuras y rutinas.
 *
 * @security Se requiere la membresía correspondiente del instalador. El
 * rol efectivo cambia sin abrir una conexión nueva.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la ruta de búsqueda inicial de la construcción.
 *
 * @details Prioriza rutasvzla, seguido de public y extensions. Los
 * archivos incluidos pueden modificar el search_path de la sesión y las
 * rutinas pueden fijar su propio search_path.
 *
 * @warning Reservar CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, public, extensions;

/**
 * @brief Fase 01: crear las tablas y restricciones locales.
 *
 * @details Incluye 17 archivos de capacidad. Las claves foráneas entre
 * tablas se incorporan en fase 02, después de que existan sus destinos.
 *
 * @expected Todas las relaciones requeridas existen antes de continuar.
 */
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

/**
 * @brief Fase 02: integrar las claves foráneas.
 *
 * @details Los 17 archivos declaran referencias después de crear las
 * tablas, con las acciones referenciales del modelo.
 *
 * @expected Las relaciones quedan vinculadas antes de instalar reglas
 * de negocio.
 */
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

/**
 * @brief Fase 03: instalar reglas, vistas y rutinas.
 *
 * @details Incluye 27 archivos, conservando el orden establecido de
 * dependencias entre identidades, gestión, consultas e indicadores.
 *
 * @expected Las firmas requeridas para las concesiones de fase 04 están
 * disponibles.
 */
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

/**
 * @brief Fase 04: aplicar los privilegios explícitos de las
 * capacidades.
 *
 * @details Incluye 26 archivos de seguridad. Las concesiones se
 * realizan sobre objetos existentes y no sustituyen las comprobaciones
 * de identidad y negocio de las rutinas.
 *
 * @security rls-selectivo.sql se incluye al final de esta fase.
 */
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

/**
 * @brief Instalar RLS selectivo después de los permisos por capacidad.
 *
 * @details Configura políticas en competencia e incidencia y los
 * permisos y propietarios de las rutinas de lectura correspondientes.
 *
 * @see database/04_seguridad/rls-selectivo.sql
 */
\ir 04_seguridad/rls-selectivo.sql

/**
 * @brief Establecer el valor predeterminado de carga demostrativa.
 *
 * @details La expresión de existencia de psql evita sobrescribir
 * load_demo_data si se proporcionó mediante -v. Si no existe, el bloque
 * else la inicializa a true.
 */
\if :{?load_demo_data}
\else
\set load_demo_data true
\endif

/**
 * @brief Ejecutar opcionalmente la fase 05.
 *
 * @param load_demo_data Booleano interpretado por psql.
 *
 * @details false construye la base sin los datos de esta fase; true
 * ejecuta las 18 inclusiones. No se omiten las estructuras, reglas ni
 * permisos.
 */
\if :load_demo_data

/**
 * @brief Preparar el territorio y patrimonio iniciales.
 *
 * @details El catálogo precede a hitos, anclajes 3D y eventos para que
 * existan sus referencias.
 */
\ir 05_datos/territorio-catalogo.sql
\ir 05_datos/patrimonio-hitos.sql
\ir 05_datos/patrimonio-anclajes-3d.sql
\ir 05_datos/patrimonio-eventos.sql

/**
 * @brief Preparar movilidad y dependencias para rutas y recorridos.
 *
 * @details Se cargan vías y tramos, paradas, dependencias de actores,
 * rutas, guías y recorridos en el orden original.
 */
\ir 05_datos/movilidad-vias-y-tramos.sql
\ir 05_datos/movilidad-paradas.sql
\ir 05_datos/demo-dependencias-sebastian.sql
\ir 05_datos/rutas-gestion.sql
\ir 05_datos/guias-contrataciones.sql
\ir 05_datos/rutas-recorridos.sql

/**
 * @brief Preparar instituciones y actores de demostración.
 *
 * @details Las instituciones preceden a actores-v18 y a los escenarios
 * que requieren sus cuentas y competencias.
 */
\ir 05_datos/instituciones-entes.sql
\ir 05_datos/actores-v18.sql

/**
 * @brief Preparar datos de apoyo y operaciones de demostración.
 *
 * @details Conserva la secuencia de dependencias de incidencias,
 * servicios y transbordos, evaluaciones, credenciales y reportes de
 * promociones.
 */
\ir 05_datos/demo-dependencias-javier.sql
\ir 05_datos/incidencias-gestion.sql
\ir 05_datos/movilidad-servicios-y-transbordos.sql
\ir 05_datos/evaluaciones-publicacion.sql
\ir 05_datos/credenciales-gestion.sql
\ir 05_datos/reportes-promociones.sql
-- Volumen realista para la demostración (Sebastián), al final: usa todo lo anterior.
\ir 05_datos/volumen-ampliado.sql
\endif

/**
 * @brief Confirmar la construcción y comprobar las restricciones
 * diferidas pendientes.
 *
 * @post Solo un COMMIT satisfactorio hace definitivos los cambios
 * transaccionales. La ejecución de las pruebas funcionales y la
 * instalación del trabajo periódico se realizan mediante otros
 * archivos.
 */
COMMIT;