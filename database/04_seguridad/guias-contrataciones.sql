-- ============================================================
/**
 * @file database/04_seguridad/guias-contrataciones.sql
 * @author Sebastián Armas
 * @brief Establece la separación de privilegios entre la
 * administración de guías y su consulta y contratación por visitantes.
 * @spec SDD-MR-01
 *
 * @role PUBLIC, rol_administrador, rol_visitante
 *
 * @privileges rol_administrador
 * 1. sp_registrar_guia(VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB)
 * 2. fn_consultar_guias()
 * 3. fn_consultar_guia(VARCHAR, VARCHAR)
 * 4. sp_modificar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB)
 * 5. sp_eliminar_guia(VARCHAR, VARCHAR)
 * 6. sp_adscribir_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR)
 * 7. sp_quitar_adscripcion(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR)
 *
 * @privileges rol_visitante
 * 1. fn_consultar_guias_ruta(VARCHAR, VARCHAR, VARCHAR)
 * 2. sp_contratar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, INTEGER)
 *
 * @pre Las rutinas de la fase 03 y los roles del esquema deben
 * existir.
 *
 * @details HU-29.1 a HU-29.4 y HU-28 corresponden a la administración;
 * VA-3 corresponde al visitante. Se retiran los privilegios de PUBLIC
 * y se concede EXECUTE de forma explícita a cada rol funcional.
 *
 * @security fn_hash_contrasena_guia, sp_guardar_listas_guia,
 * fn_verificar_zona_guia y fn_verificar_contratacion_adscrita son
 * auxiliares internos sin concesiones directas en este archivo. Las
 * rutinas funcionales comprueban la identidad con
 * fn_administrador_actual() o fn_visitante_actual().
 *
 * EXECUTE habilita la invocación de la firma indicada. No concede
 * privilegios directos sobre las tablas ni reemplaza las
 * comprobaciones internas de identidad, pertenencia o competencia.
 *
 * @see database/00_esquema.sql
 *
 * @see database/03_reglas/guias-contrataciones.sql
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda de la sesión de construcción.
 *
 * @details Prioriza rutasvzla, seguido de public y extensions.
 * PostgreSQL conserva la resolución implícita de pg_catalog y pg_temp.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Restringe el registro de guías a la administración.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege REVOKE ALL FROM PUBLIC; GRANT EXECUTE TO
 * rol_administrador
 *
 * @details Recibe la clave RTN/licencia, acreditación, trayectoria,
 * tarifa, contraseña, idiomas, especialidades y zonas. Habilita el
 * alta mediante la rutina, no la escritura directa sobre las
 * relaciones.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos.
 *
 * REVOKE elimina los privilegios concedidos a PUBLIC sobre esta firma.
 * No elimina privilegios concedidos por otras vías, como membresías o
 * concesiones directas.
 *
 * @see sp_registrar_guia
 */
REVOKE ALL ON PROCEDURE sp_registrar_guia(VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_guia(VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) TO rol_administrador;

/**
 * @brief Restringe la consulta del catálogo administrativo de guías.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege REVOKE ALL FROM PUBLIC; GRANT EXECUTE TO
 * rol_administrador
 *
 * @details Devuelve un resumen de perfiles, idiomas, especialidades,
 * zonas, rutas y actividad asociada. El catálogo administrativo es
 * distinto de la consulta de guías de una ruta por el visitante.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos.
 *
 * REVOKE elimina los privilegios concedidos a PUBLIC sobre esta firma.
 * No elimina privilegios concedidos por otras vías, como membresías o
 * concesiones directas.
 *
 * @see fn_consultar_guias
 */
REVOKE ALL ON FUNCTION fn_consultar_guias() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_guias() TO rol_administrador;

/**
 * @brief Restringe la consulta administrativa de un guía específico.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege REVOKE ALL FROM PUBLIC; GRANT EXECUTE TO
 * rol_administrador
 *
 * @details Recibe el RTN y código de licencia. Recupera el perfil,
 * tarifa, idiomas, especialidades, zonas y rutas del guía
 * identificado.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos.
 *
 * REVOKE elimina los privilegios concedidos a PUBLIC sobre esta firma.
 * No elimina privilegios concedidos por otras vías, como membresías o
 * concesiones directas.
 *
 * @see fn_consultar_guia
 */
REVOKE ALL ON FUNCTION fn_consultar_guia(VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_guia(VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Restringe la modificación del perfil de un guía.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege REVOKE ALL FROM PUBLIC; GRANT EXECUTE TO
 * rol_administrador
 *
 * @details Recibe la clave anterior y la nueva, además de los datos
 * profesionales, contraseña y listas asociadas. La rutina bloquea el
 * guía antes de modificarlo.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos.
 *
 * REVOKE elimina los privilegios concedidos a PUBLIC sobre esta firma.
 * No elimina privilegios concedidos por otras vías, como membresías o
 * concesiones directas.
 *
 * @see sp_modificar_guia
 */
REVOKE ALL ON PROCEDURE sp_modificar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) TO rol_administrador;

/**
 * @brief Restringe la eliminación administrativa de guías.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege REVOKE ALL FROM PUBLIC; GRANT EXECUTE TO
 * rol_administrador
 *
 * @details Recibe RTN y licencia, localiza el perfil y su cuenta y
 * solicita la eliminación conforme a las restricciones existentes.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos.
 *
 * REVOKE elimina los privilegios concedidos a PUBLIC sobre esta firma.
 * No elimina privilegios concedidos por otras vías, como membresías o
 * concesiones directas.
 *
 * @see sp_eliminar_guia
 */
REVOKE ALL ON PROCEDURE sp_eliminar_guia(VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_guia(VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Restringe la adscripción de guías a rutas.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege REVOKE ALL FROM PUBLIC; GRANT EXECUTE TO
 * rol_administrador
 *
 * @details Recibe la clave del guía y la clave natural de la ruta.
 * Inserta la asociación sirve; las restricciones determinan si la
 * asociación es válida.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos.
 *
 * REVOKE elimina los privilegios concedidos a PUBLIC sobre esta firma.
 * No elimina privilegios concedidos por otras vías, como membresías o
 * concesiones directas.
 *
 * @see sp_adscribir_guia
 */
REVOKE ALL ON PROCEDURE sp_adscribir_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_adscribir_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Restringe la eliminación de una adscripción de guía.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege REVOKE ALL FROM PUBLIC; GRANT EXECUTE TO
 * rol_administrador
 *
 * @details Recibe la clave del guía y de la ruta y elimina la
 * asociación sirve correspondiente. No equivale a eliminar al guía o a
 * la ruta.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos.
 *
 * REVOKE elimina los privilegios concedidos a PUBLIC sobre esta firma.
 * No elimina privilegios concedidos por otras vías, como membresías o
 * concesiones directas.
 *
 * @see sp_quitar_adscripcion
 */
REVOKE ALL ON PROCEDURE sp_quitar_adscripcion(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_quitar_adscripcion(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Permite consultar los guías de una ruta fija.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege REVOKE ALL FROM PUBLIC; GRANT EXECUTE TO rol_visitante
 *
 * @details Recibe estado, municipio y nombre de ruta. Comprueba que la
 * ruta fija exista y devuelve los datos profesionales de los guías
 * asociados.
 *
 * @security La rutina resuelve la identidad mediante
 * fn_visitante_actual(); el rol por sí solo no acredita la identidad
 * de la cuenta.
 *
 * REVOKE elimina los privilegios concedidos a PUBLIC sobre esta firma.
 * No elimina privilegios concedidos por otras vías, como membresías o
 * concesiones directas.
 *
 * @see fn_consultar_guias_ruta
 */
REVOKE ALL ON FUNCTION fn_consultar_guias_ruta(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_guias_ruta(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;

/**
 * @brief Permite contratar un guía para una ruta fija.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege REVOKE ALL FROM PUBLIC; GRANT EXECUTE TO rol_visitante
 *
 * @details Recibe la clave del guía, la clave natural de la ruta y la
 * fecha. La sentencia original incluye INTEGER al final; la
 * declaración de fase 03 lo identifica como parámetro OUT de la
 * contratación.
 *
 * @security La rutina resuelve la identidad mediante
 * fn_visitante_actual(); el rol por sí solo no acredita la identidad
 * de la cuenta.
 *
 * REVOKE elimina los privilegios concedidos a PUBLIC sobre esta firma.
 * No elimina privilegios concedidos por otras vías, como membresías o
 * concesiones directas.
 *
 * @see sp_contratar_guia
 */
REVOKE ALL ON PROCEDURE sp_contratar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_contratar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, INTEGER) TO rol_visitante;