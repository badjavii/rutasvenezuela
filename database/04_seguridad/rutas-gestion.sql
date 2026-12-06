-- ============================================================
/**
 * @file database/04_seguridad/rutas-gestion.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de rutas gestion.
 * @spec SDD-MR-04
 * @role PUBLIC, rol_administrador, rol_visitante
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/rutas-gestion.sql
-- Responsable: Sebastián Armas

-- Spec: specs/mobility-routes/rutas-gestion/spec.md (sección 5: actúan rol_administrador
-- y rol_visitante). HU-17.1 a HU-17.4 las ejecuta solo el administrador; HU-03 y
-- HU-25.1 a HU-25.4, solo el visitante. Dentro de cada rutina, fn_administrador_actual()
-- o fn_visitante_actual() comprueba la cuenta. sp_guardar_secuencia_ruta,
-- sp_guardar_ruta_turistica, fn_secuencia_ruta y fn_historial_ruta son internas: no
-- reciben EXECUTE.

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Retira ALL sobre sp_registrar_ruta_fija de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_registrar_ruta_fija
 */
REVOKE ALL ON PROCEDURE sp_registrar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_ruta_fija a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_ruta_fija
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_rutas_fijas de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_consultar_rutas_fijas
 */
REVOKE ALL ON FUNCTION fn_consultar_rutas_fijas() FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_rutas_fijas a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_rutas_fijas
 */
GRANT EXECUTE ON FUNCTION fn_consultar_rutas_fijas() TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_elementos_ruta_fija de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_elementos_ruta_fija
 */
REVOKE ALL ON FUNCTION fn_elementos_ruta_fija() FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_elementos_ruta_fija a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_elementos_ruta_fija
 */
GRANT EXECUTE ON FUNCTION fn_elementos_ruta_fija() TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_ruta_fija de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_consultar_ruta_fija
 */
REVOKE ALL ON FUNCTION fn_consultar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_ruta_fija a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_ruta_fija
 */
GRANT EXECUTE ON FUNCTION fn_consultar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_modificar_ruta_fija de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_modificar_ruta_fija
 */
REVOKE ALL ON PROCEDURE sp_modificar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_modificar_ruta_fija a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_modificar_ruta_fija
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_eliminar_ruta_fija de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_eliminar_ruta_fija
 */
REVOKE ALL ON PROCEDURE sp_eliminar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_eliminar_ruta_fija a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_eliminar_ruta_fija
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Retira ALL sobre fn_listar_rutas de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_listar_rutas
 */
REVOKE ALL ON FUNCTION fn_listar_rutas(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_listar_rutas a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La visibilidad de las rutas y la propiedad de las rutas dinámicas se verifican en
 * las rutinas correspondientes.
 * @see fn_listar_rutas
 */
GRANT EXECUTE ON FUNCTION fn_listar_rutas(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
/**
 * @brief Retira ALL sobre fn_categorias_explorar de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_categorias_explorar
 */
REVOKE ALL ON FUNCTION fn_categorias_explorar() FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_categorias_explorar a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La visibilidad de las rutas y la propiedad de las rutas dinámicas se verifican en
 * las rutinas correspondientes.
 * @see fn_categorias_explorar
 */
GRANT EXECUTE ON FUNCTION fn_categorias_explorar() TO rol_visitante;
/**
 * @brief Retira ALL sobre fn_territorios_explorar de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_territorios_explorar
 */
REVOKE ALL ON FUNCTION fn_territorios_explorar() FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_territorios_explorar a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La visibilidad de las rutas y la propiedad de las rutas dinámicas se verifican en
 * las rutinas correspondientes.
 * @see fn_territorios_explorar
 */
GRANT EXECUTE ON FUNCTION fn_territorios_explorar() TO rol_visitante;
/**
 * @brief Retira ALL sobre fn_detalle_ruta de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_detalle_ruta
 */
REVOKE ALL ON FUNCTION fn_detalle_ruta(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_detalle_ruta a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La visibilidad de las rutas y la propiedad de las rutas dinámicas se verifican en
 * las rutinas correspondientes.
 * @see fn_detalle_ruta
 */
GRANT EXECUTE ON FUNCTION fn_detalle_ruta(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
/**
 * @brief Retira ALL sobre sp_registrar_ruta_dinamica de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_registrar_ruta_dinamica
 */
REVOKE ALL ON PROCEDURE sp_registrar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_ruta_dinamica a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La visibilidad de las rutas y la propiedad de las rutas dinámicas se verifican en
 * las rutinas correspondientes.
 * @see sp_registrar_ruta_dinamica
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_visitante;
/**
 * @brief Retira ALL sobre fn_consultar_mis_rutas de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_consultar_mis_rutas
 */
REVOKE ALL ON FUNCTION fn_consultar_mis_rutas() FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_mis_rutas a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La visibilidad de las rutas y la propiedad de las rutas dinámicas se verifican en
 * las rutinas correspondientes.
 * @see fn_consultar_mis_rutas
 */
GRANT EXECUTE ON FUNCTION fn_consultar_mis_rutas() TO rol_visitante;
/**
 * @brief Retira ALL sobre fn_hitos_ruta_dinamica de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_hitos_ruta_dinamica
 */
REVOKE ALL ON FUNCTION fn_hitos_ruta_dinamica() FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_hitos_ruta_dinamica a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La visibilidad de las rutas y la propiedad de las rutas dinámicas se verifican en
 * las rutinas correspondientes.
 * @see fn_hitos_ruta_dinamica
 */
GRANT EXECUTE ON FUNCTION fn_hitos_ruta_dinamica() TO rol_visitante;
/**
 * @brief Retira ALL sobre fn_consultar_mi_ruta de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_consultar_mi_ruta
 */
REVOKE ALL ON FUNCTION fn_consultar_mi_ruta(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_mi_ruta a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La visibilidad de las rutas y la propiedad de las rutas dinámicas se verifican en
 * las rutinas correspondientes.
 * @see fn_consultar_mi_ruta
 */
GRANT EXECUTE ON FUNCTION fn_consultar_mi_ruta(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
/**
 * @brief Retira ALL sobre sp_modificar_ruta_dinamica de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_modificar_ruta_dinamica
 */
REVOKE ALL ON PROCEDURE sp_modificar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_modificar_ruta_dinamica a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La visibilidad de las rutas y la propiedad de las rutas dinámicas se verifican en
 * las rutinas correspondientes.
 * @see sp_modificar_ruta_dinamica
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_visitante;
/**
 * @brief Retira ALL sobre sp_eliminar_ruta_dinamica de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_eliminar_ruta_dinamica
 */
REVOKE ALL ON PROCEDURE sp_eliminar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_eliminar_ruta_dinamica a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La visibilidad de las rutas y la propiedad de las rutas dinámicas se verifican en
 * las rutinas correspondientes.
 * @see sp_eliminar_ruta_dinamica
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
