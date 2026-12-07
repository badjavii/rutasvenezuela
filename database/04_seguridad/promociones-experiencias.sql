-- ============================================================
/**
 * @file database/04_seguridad/promociones-experiencias.sql
 *
 * @author Valeria Loreto
 *
 * @brief Separa las consultas de promociones del visitante de la gestión de
 * experiencias por comercios y guías.
 *
 * @spec SDD-AC-04
 *
 * @role rol_visitante, rol_comercio, rol_guia
 *
 * @privileges
 * rol_visitante:
 * 1. fn_experiencias_vigentes
 * 2. fn_rutas_para_promociones
 *
 * rol_comercio, rol_guia:
 * 1. fn_opciones_experiencia
 * 2. fn_mis_experiencias
 * 3. sp_registrar_experiencia
 * 4. sp_modificar_experiencia
 * 5. sp_eliminar_experiencia
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. El
 * contexto de construcción debe resolver las firmas en rutasvzla.
 *
 * @details HU-32 habilita la consulta de promociones al visitante. HU-18
 * permite al comercio promotor y al guía gestionar las ediciones vinculadas a
 * su identidad. fn_actor_experiencias() resuelve el actor a partir del rol y
 * de la cuenta transaccional.
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. Las vistas auxiliares y las funciones de
 * verificación y bloqueo no reciben concesiones directas aquí. La
 * autorización de las escrituras y las restricciones de vínculos y reservas
 * permanecen en la fase 03.
 *
 * @note La fase 00 establece la revocación de EXECUTE por defecto para las
 * rutinas creadas por rv_owner; este archivo únicamente concede los permisos
 * enumerados.
 *
 * @see specs/actors-commerce/promociones-experiencias/spec.md
 *
 * @see database/03_reglas/promociones-experiencias.sql
 *
 * @see docs/development/security.md
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Consultar promociones vigentes de una ruta.
 *
 * @role rol_visitante
 *
 * @privilege EXECUTE
 *
 * @details Recupera las ediciones asociadas a la ruta seleccionada dentro del
 * intervalo inclusivo de activación y vencimiento, según la fecha de Caracas.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_experiencias_vigentes
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_experiencias_vigentes(varchar,varchar,varchar) TO rol_visitante;

/**
 * @brief Consultar rutas elegibles para promociones.
 *
 * @role rol_visitante
 *
 * @privilege EXECUTE
 *
 * @details Enumera rutas fijas y dinámicas públicas, aun cuando no tengan
 * experiencias vigentes. No concede gestión sobre dichas rutas.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_rutas_para_promociones
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_rutas_para_promociones() TO rol_visitante;

/**
 * @brief Consultar opciones de gestión y experiencias propias.
 *
 * @role rol_comercio, rol_guia
 *
 * @privilege EXECUTE
 *
 * @details fn_opciones_experiencia devuelve catálogos de comercios, guías,
 * rutas elegibles e hitos para el formulario, además de la identidad propia.
 * fn_mis_experiencias limita las ediciones a las que vinculan al actor como
 * promotor o guía. No se debe confundir la lectura de catálogos con la
 * propiedad de una edición.
 *
 * @security La identidad se resuelve mediante fn_actor_experiencias() según
 * el rol actual.
 *
 * @see fn_opciones_experiencia
 *
 * @see fn_mis_experiencias
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_opciones_experiencia(), rutasvzla.fn_mis_experiencias()
    TO rol_comercio, rol_guia;

/**
 * @brief Registrar una edición de experiencia.
 *
 * @role rol_comercio, rol_guia
 *
 * @privilege EXECUTE
 *
 * @details El comercio debe figurar como promotor o el guía como director,
 * según el actor actual. Los parámetros JSONB representan las claves y
 * asociaciones; no sustituyen la identidad de sesión.
 *
 * @security La identidad se resuelve mediante fn_actor_experiencias() según
 * el rol actual.
 *
 * @see sp_registrar_experiencia
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_registrar_experiencia(varchar,date,date,text,numeric,integer,numeric,varchar,varchar,jsonb,jsonb,jsonb,jsonb)
    TO rol_comercio, rol_guia;

/**
 * @brief Modificar o eliminar experiencias propias.
 *
 * @role rol_comercio, rol_guia
 *
 * @privilege EXECUTE
 *
 * @details Ambos procedimientos comprueban y bloquean la edición mediante
 * fn_bloquear_experiencia_propia(). La modificación verifica RR-134 respecto
 * de las credenciales existentes; la eliminación conserva las restricciones
 * referenciales.
 *
 * @security La identidad se resuelve mediante fn_actor_experiencias() según
 * el rol actual.
 *
 * @see sp_modificar_experiencia
 *
 * @see sp_eliminar_experiencia
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_modificar_experiencia(varchar,date,varchar,date,date,text,numeric,integer,numeric,varchar),
    rutasvzla.sp_eliminar_experiencia(varchar,date) TO rol_comercio, rol_guia;