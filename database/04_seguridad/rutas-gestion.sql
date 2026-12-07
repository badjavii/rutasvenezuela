-- ============================================================
/**
 * @file database/04_seguridad/rutas-gestion.sql
 *
 * @author Sebastián Armas
 *
 * @brief Separa la gestión administrativa de rutas fijas, la exploración de
 * rutas y la gestión de rutas dinámicas propias.
 *
 * @spec SDD-MR-04
 *
 * @role PUBLIC, rol_administrador, rol_visitante
 *
 * @privileges
 * rol_administrador:
 * 1. sp_registrar_ruta_fija
 * 2. fn_consultar_rutas_fijas
 * 3. fn_elementos_ruta_fija
 * 4. fn_consultar_ruta_fija
 * 5. sp_modificar_ruta_fija
 * 6. sp_eliminar_ruta_fija
 *
 * rol_visitante:
 * 1. fn_listar_rutas
 * 2. fn_categorias_explorar
 * 3. fn_territorios_explorar
 * 4. fn_detalle_ruta
 * 5. sp_registrar_ruta_dinamica
 * 6. fn_consultar_mis_rutas
 * 7. fn_hitos_ruta_dinamica
 * 8. fn_consultar_mi_ruta
 * 9. sp_modificar_ruta_dinamica
 * 10. sp_eliminar_ruta_dinamica
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. La
 * construcción se ejecuta con autoridad suficiente para administrar los
 * privilegios.
 *
 * @details HU-17.1 a HU-17.4 corresponden al administrador; HU-03 y HU-25.1 a
 * HU-25.4 al visitante. Las rutinas resuelven la identidad mediante
 * fn_administrador_actual() o fn_visitante_actual(), según su contrato.
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. sp_guardar_secuencia_ruta,
 * sp_guardar_ruta_turistica, fn_secuencia_ruta, fn_historial_ruta y
 * fn_ruta_visible son auxiliares internos sin concesiones directas en este
 * archivo. Las reglas de visibilidad y autoría se comprueban en las rutinas
 * funcionales.
 *
 * @note REVOKE ALL FROM PUBLIC retira la concesión pública de las firmas
 * indicadas, sin cancelar privilegios independientes o adquiridos por
 * membresía.
 *
 * @see specs/mobility-routes/rutas-gestion/spec.md
 *
 * @see database/03_reglas/rutas-gestion.sql
 *
 * @see docs/development/security.md
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Configura la resolución de nombres en la sesión de construcción.
 *
 * @details Prioriza rutasvzla para las firmas no calificadas; los demás
 * esquemas conservan el orden indicado en la sentencia.
 *
 * @warning La capacidad de crear objetos en los esquemas de búsqueda debe
 * reservarse a roles de confianza. Este SET no modifica el search_path fijado
 * dentro de las rutinas.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Registrar una ruta fija.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Habilita la creación administrativa de la ruta y de su secuencia.
 * Las restricciones diferidas comprueban el estado final de las asociaciones.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_registrar_ruta_fija
 */
REVOKE ALL ON PROCEDURE sp_registrar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_administrador;

/**
 * @brief Consultar el listado de rutas fijas.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite recuperar las rutas fijas para su mantenimiento
 * administrativo.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see fn_consultar_rutas_fijas
 */
REVOKE ALL ON FUNCTION fn_consultar_rutas_fijas() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_rutas_fijas() TO rol_administrador;

/**
 * @brief Consultar elementos para construir rutas fijas.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Habilita el catálogo de elementos utilizables en el formulario de
 * gestión de rutas fijas, sin conceder acceso directo a sus relaciones.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see fn_elementos_ruta_fija
 */
REVOKE ALL ON FUNCTION fn_elementos_ruta_fija() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_elementos_ruta_fija() TO rol_administrador;

/**
 * @brief Consultar el detalle de una ruta fija.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite recuperar la ruta identificada por su clave natural y la
 * información necesaria para su edición.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see fn_consultar_ruta_fija
 */
REVOKE ALL ON FUNCTION fn_consultar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Modificar una ruta fija.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite actualizar la clave, los datos y la secuencia de una ruta
 * fija mediante el contrato administrativo. Las restricciones de integridad
 * permanecen aplicables.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_modificar_ruta_fija
 */
REVOKE ALL ON PROCEDURE sp_modificar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_administrador;

/**
 * @brief Eliminar una ruta fija.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Autoriza solicitar la eliminación de la ruta fija indicada; no
 * permite omitir las dependencias referenciales.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_eliminar_ruta_fija
 */
REVOKE ALL ON PROCEDURE sp_eliminar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Explorar rutas turísticas.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details Permite listar las rutas accesibles al visitante con los filtros
 * del contrato HU-03. Las rutas dinámicas privadas de terceros no deben
 * incorporarse a esa consulta.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_listar_rutas
 */
REVOKE ALL ON FUNCTION fn_listar_rutas(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_listar_rutas(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;

/**
 * @brief Consultar categorías para explorar rutas.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details Habilita las opciones de clasificación de la exploración. No
 * autoriza operaciones administrativas sobre categorías.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_categorias_explorar
 */
REVOKE ALL ON FUNCTION fn_categorias_explorar() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_categorias_explorar() TO rol_visitante;

/**
 * @brief Consultar territorios para explorar rutas.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details Permite recuperar las opciones territoriales de la exploración sin
 * abrir SELECT sobre los catálogos administrativos.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_territorios_explorar
 */
REVOKE ALL ON FUNCTION fn_territorios_explorar() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_territorios_explorar() TO rol_visitante;

/**
 * @brief Consultar el detalle de una ruta visible.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details La clave natural selecciona una ruta; la rutina comprueba su
 * visibilidad para el visitante. El permiso no permite consultar
 * arbitrariamente una ruta privada ajena.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_detalle_ruta
 */
REVOKE ALL ON FUNCTION fn_detalle_ruta(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_detalle_ruta(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;

/**
 * @brief Registrar una ruta dinámica propia.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details La autoría se determina a partir del visitante actual. Permite
 * definir los datos, la visibilidad y la secuencia de su nueva ruta bajo las
 * restricciones de integridad.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see sp_registrar_ruta_dinamica
 */
REVOKE ALL ON PROCEDURE sp_registrar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_visitante;

/**
 * @brief Consultar rutas dinámicas propias.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details La relación crea vincula el listado al visitante identificado por
 * la cuenta de la transacción.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_consultar_mis_rutas
 */
REVOKE ALL ON FUNCTION fn_consultar_mis_rutas() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_mis_rutas() TO rol_visitante;

/**
 * @brief Consultar hitos para construir rutas dinámicas.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details Habilita la consulta de elementos patrimoniales para el formulario
 * de creación o edición, sin conceder mantenimiento de hitos.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_hitos_ruta_dinamica
 */
REVOKE ALL ON FUNCTION fn_hitos_ruta_dinamica() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_hitos_ruta_dinamica() TO rol_visitante;

/**
 * @brief Consultar una ruta dinámica propia.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details La clave natural identifica la ruta y la rutina verifica que
 * pertenezca al visitante actual, con independencia de su visibilidad pública
 * o privada.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_consultar_mi_ruta
 */
REVOKE ALL ON FUNCTION fn_consultar_mi_ruta(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_mi_ruta(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;

/**
 * @brief Modificar una ruta dinámica propia.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details La operación requiere la autoría de la ruta. El permiso permite
 * solicitar cambios de datos, visibilidad y secuencia, pero no modificar
 * rutas ajenas.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see sp_modificar_ruta_dinamica
 */
REVOKE ALL ON PROCEDURE sp_modificar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_visitante;

/**
 * @brief Eliminar una ruta dinámica propia.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details La autorización se limita a la ruta del visitante actual y
 * mantiene las restricciones referenciales aplicables a la baja.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see sp_eliminar_ruta_dinamica
 */
REVOKE ALL ON PROCEDURE sp_eliminar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;