-- ============================================================
/**
 * @file database/04_seguridad/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Distribuye los permisos de reporte, consulta, verificación,
 * prórroga y cierre de incidencias.
 * @spec SDD-TP-02
 *
 * @role rol_visitante, rol_guia, rol_funcionario
 *
 * @privileges rol_visitante, rol_guia, rol_funcionario
 * 1. sp_reportar_incidencia(TIMESTAMP,DATE,VARCHAR,TEXT,JSONB,JSONB)
 * 2. fn_consultar_objetivos_incidencia()
 *
 * @privileges rol_funcionario
 * 1. fn_consultar_incidencias()
 * 2. sp_verificar_incidencia(INTEGER,BOOLEAN,VARCHAR)
 * 3. sp_prorrogar_incidencia(INTEGER,DATE,TEXT)
 * 4. sp_cerrar_incidencia(INTEGER)
 * 5. fn_detalle_incidencias_gestion()
 *
 * @pre Las rutinas de la fase 03 y los roles del esquema deben
 * existir.
 *
 * @details Distingue la creación de reportes por visitantes, guías y
 * funcionarios de su gestión institucional. Las consultas de gestión
 * se integran posteriormente con las políticas RLS de competencia e
 * incidencia.
 *
 * @security La identidad se obtiene del contexto transaccional. Las
 * operaciones de gestión comprueban la competencia institucional en
 * las rutinas; las consultas fn_consultar_incidencias y
 * fn_detalle_incidencias_gestion pasan a rv_reader en
 * rls-selectivo.sql.
 *
 * EXECUTE habilita la invocación de la firma indicada. No concede
 * privilegios directos sobre las tablas ni reemplaza las
 * comprobaciones internas de identidad, pertenencia o competencia.
 *
 * @see database/00_esquema.sql
 *
 * @see database/03_reglas/incidencias-gestion.sql
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda de la sesión de construcción.
 *
 * @details Prioriza rutasvzla y pg_catalog para resolver las firmas
 * sin calificar.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Permite registrar reportes de incidencias.
 *
 * @role rol_visitante, rol_guia, rol_funcionario
 *
 * @privilege EXECUTE
 *
 * @details La rutina recibe la fecha de detección, fecha estimada,
 * severidad, narrativa y objetivos geográficos. Registra la cuenta que
 * genera el reporte. Visitantes y guías generan incidencias
 * preliminares; funcionarios generan incidencias activas. El número de
 * reporte se devuelve como OUT.
 *
 * @security Comprueba el rol y la identidad específica del actor. La
 * competencia y las condiciones del reporte permanecen sujetas a las
 * validaciones de la fase 03.
 *
 * @see sp_reportar_incidencia
 */
GRANT EXECUTE ON PROCEDURE sp_reportar_incidencia(TIMESTAMP,DATE,VARCHAR,TEXT,JSONB,JSONB) TO rol_visitante,rol_guia,rol_funcionario;

/**
 * @brief Permite consultar incidencias del ámbito institucional del
 * funcionario.
 *
 * @role rol_funcionario
 *
 * @privilege EXECUTE
 *
 * @details La función obtiene el funcionario actual, restringe los
 * reportes por su adscripción y competencia territorial, y calcula el
 * estado vigente de las incidencias.
 *
 * @security rls-selectivo.sql cambia el propietario de la función a
 * rv_reader para que las lecturas sujetas a RLS se evalúen con dicho
 * rol. No concede SELECT directo a rol_funcionario.
 *
 * @see fn_consultar_incidencias
 *
 * @see fn_funcionario_actual
 *
 * @see database/04_seguridad/rls-selectivo.sql
 */
GRANT EXECUTE ON FUNCTION fn_consultar_incidencias() TO rol_funcionario;

/**
 * @brief Permite gestionar el ciclo de vida de las incidencias.
 *
 * @role rol_funcionario
 *
 * @privilege EXECUTE
 *
 * @details sp_verificar_incidencia() confirma o descarta una
 * preliminar. sp_prorrogar_incidencia() registra una nueva fecha y su
 * justificación conforme a RR-92. sp_cerrar_incidencia() registra el
 * cierre de una incidencia activa y la cambia a resuelta.
 *
 * @security Las tres rutinas bloquean la incidencia y comprueban
 * fn_funcionario_competente(). Las escrituras se autorizan mediante
 * los procedimientos, no mediante las políticas SELECT de rv_reader.
 *
 * @see sp_verificar_incidencia
 *
 * @see sp_prorrogar_incidencia
 *
 * @see sp_cerrar_incidencia
 *
 * @see fn_funcionario_competente
 */
GRANT EXECUTE ON PROCEDURE sp_verificar_incidencia(INTEGER,BOOLEAN,VARCHAR),sp_prorrogar_incidencia(INTEGER,DATE,TEXT),sp_cerrar_incidencia(INTEGER) TO rol_funcionario;

/**
 * @brief Permite consultar los hitos y tramos disponibles para
 * seleccionar objetivos de reporte.
 *
 * @role rol_visitante, rol_guia, rol_funcionario
 *
 * @privilege EXECUTE
 *
 * @details La función construye los catálogos JSONB utilizados por el
 * formulario de incidencias. La consulta del catálogo no implica que
 * todos los objetivos puedan gestionarse por cualquier funcionario.
 *
 * @security Comprueba la identidad según el rol efectivo. No sustituye
 * las validaciones de competencia y objetivos al registrar o gestionar
 * incidencias.
 *
 * @see fn_consultar_objetivos_incidencia
 */
GRANT EXECUTE ON FUNCTION fn_consultar_objetivos_incidencia() TO rol_visitante,rol_guia,rol_funcionario;

/**
 * @brief Permite consultar el detalle institucional de las
 * incidencias.
 *
 * @role rol_funcionario
 *
 * @privilege EXECUTE
 *
 * @details La función recorre los resultados de
 * fn_consultar_incidencias() e incorpora la fecha límite, el hito y
 * los tramos afectados mediante consultas y agregaciones JSONB.
 *
 * @security rls-selectivo.sql transfiere la propiedad a rv_reader. La
 * consulta reutiliza el alcance de fn_consultar_incidencias() y opera
 * con los privilegios de lectura previstos para el rol interno, no con
 * acceso directo del funcionario.
 *
 * @see fn_detalle_incidencias_gestion
 *
 * @see fn_consultar_incidencias
 *
 * @see database/04_seguridad/rls-selectivo.sql
 */
GRANT EXECUTE ON FUNCTION fn_detalle_incidencias_gestion() TO rol_funcionario;