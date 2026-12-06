-- ============================================================
/**
 * @file database/04_seguridad/promociones-experiencias.sql
 * @author Valeria Loreto
 * @brief Controla los privilegios de acceso a las rutinas de promociones experiencias.
 * @spec SDD-AC-04
 * @role rol_visitante, rol_comercio, rol_guia
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- HU-32. La consulta requiere el rol y una cuenta de visitante.
/**
 * @brief Autoriza la invocación de fn_experiencias_vigentes a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_experiencias_vigentes
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_experiencias_vigentes(varchar,varchar,varchar) TO rol_visitante;
/**
 * @brief Autoriza la invocación de fn_rutas_para_promociones a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_rutas_para_promociones
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_rutas_para_promociones() TO rol_visitante;

/**
 * @brief Autoriza la invocación de fn_opciones_experiencia, fn_mis_experiencias a
 * rol_comercio, rol_guia.
 * @role rol_comercio, rol_guia
 * @privilege EXECUTE
 * @details operaciones del comercio dentro de su ámbito autorizado; operaciones del guía
 * dentro de su ámbito autorizado.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La rutina comprueba la pertenencia de las experiencias al actor antes de operar
 * sobre ellas.
 * @see fn_opciones_experiencia
 * @see fn_mis_experiencias
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_opciones_experiencia(), rutasvzla.fn_mis_experiencias()
    TO rol_comercio, rol_guia;
/**
 * @brief Autoriza la invocación de sp_registrar_experiencia a rol_comercio, rol_guia.
 * @role rol_comercio, rol_guia
 * @privilege EXECUTE
 * @details operaciones del comercio dentro de su ámbito autorizado; operaciones del guía
 * dentro de su ámbito autorizado.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La rutina comprueba la pertenencia de las experiencias al actor antes de operar
 * sobre ellas.
 * @see sp_registrar_experiencia
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_registrar_experiencia(varchar,date,date,text,numeric,integer,numeric,varchar,varchar,jsonb,jsonb,jsonb,jsonb)
    TO rol_comercio, rol_guia;

/**
 * @brief Autoriza la invocación de sp_modificar_experiencia, sp_eliminar_experiencia a
 * rol_comercio, rol_guia.
 * @role rol_comercio, rol_guia
 * @privilege EXECUTE
 * @details operaciones del comercio dentro de su ámbito autorizado; operaciones del guía
 * dentro de su ámbito autorizado.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La rutina comprueba la pertenencia de las experiencias al actor antes de operar
 * sobre ellas.
 * @see sp_modificar_experiencia
 * @see sp_eliminar_experiencia
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_modificar_experiencia(varchar,date,varchar,date,date,text,numeric,integer,numeric,varchar),
    rutasvzla.sp_eliminar_experiencia(varchar,date) TO rol_comercio, rol_guia;
