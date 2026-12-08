-- ============================================================
/**
 * @file database/04_seguridad/patrimonio-hitos.sql
 *
 * @author Javier Otero
 *
 * @brief Separa la administración de hitos y categorías de la consulta de la
 * ficha patrimonial por el visitante.
 *
 * @spec SDD-TP-06
 *
 * @role rol_administrador, rol_visitante
 *
 * @privileges
 * rol_administrador:
 * 1. sp_registrar_categoria
 * 2. sp_modificar_categoria
 * 3. sp_eliminar_categoria
 * 4. sp_registrar_hito
 * 5. sp_modificar_hito
 * 6. sp_eliminar_hito
 * 7. fn_consultar_categorias
 * 8. fn_consultar_hitos
 * 9. fn_consultar_hito
 *
 * rol_visitante:
 * 1. fn_ficha_hito
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. La
 * construcción se ejecuta con autoridad suficiente para administrar los
 * privilegios.
 *
 * @details HU-10 y HU-11 corresponden al contrato administrativo. La ficha
 * patrimonial constituye una operación de lectura independiente. Las rutinas
 * administrativas comprueban fn_administrador_actual(); la ficha utiliza la
 * identidad del visitante y la visibilidad de las rutas asociadas.
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. Los auxiliares de integridad y de
 * sustitución de asociaciones no reciben EXECUTE en este archivo. Las
 * restricciones y los triggers diferidos de la fase 03 siguen determinando la
 * validez de las modificaciones.
 *
 * @note La fase 00 establece la revocación de EXECUTE por defecto para las
 * rutinas creadas por rv_owner; este archivo únicamente concede los permisos
 * enumerados.
 *
 * @see specs/territory-heritage/patrimonio-hitos/spec.md
 *
 * @see database/03_reglas/patrimonio-hitos.sql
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
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Registrar una categoría patrimonial.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Permite incorporar una denominación al catálogo de categorías. La
 * unicidad se controla en el gestor.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_registrar_categoria
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_categoria(VARCHAR) TO rol_administrador;

/**
 * @brief Modificar la denominación de una categoría.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Permite cambiar la clave de una categoría existente. Las claves
 * foráneas con ON UPDATE CASCADE propagan el cambio.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_modificar_categoria
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_categoria(VARCHAR,VARCHAR) TO rol_administrador;

/**
 * @brief Eliminar una categoría patrimonial.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details La rutina comprueba RR-13 antes de retirar asociaciones: ningún
 * hito puede quedar sin categoría. El permiso no elimina esa comprobación.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_eliminar_categoria
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_categoria(VARCHAR) TO rol_administrador;

/**
 * @brief Registrar un hito y sus asociaciones.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Permite crear el hito junto con ubicación, categorías, horarios y
 * tramo opcional. Las comprobaciones de integridad se ejecutan en la capa de
 * reglas.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_registrar_hito
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,BOOLEAN,VARCHAR,NUMERIC,NUMERIC,NUMERIC,NUMERIC,VARCHAR[],JSONB,JSONB) TO rol_administrador;

/**
 * @brief Modificar un hito existente.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Permite actualizar su clave, datos descriptivos, estado operativo
 * y asociaciones. La modificación permanece sometida a las restricciones del
 * modelo.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_modificar_hito
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,BOOLEAN,VARCHAR,NUMERIC,NUMERIC,NUMERIC,NUMERIC,VARCHAR[],JSONB,JSONB) TO rol_administrador;

/**
 * @brief Eliminar un hito patrimonial.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Permite solicitar la baja del hito identificado mediante su clave
 * territorial completa. Las dependencias y restricciones determinan si
 * procede.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_eliminar_hito
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_administrador;

/**
 * @brief Consultar el catálogo de categorías.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Expone las denominaciones registradas para la administración y
 * selección de categorías.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see fn_consultar_categorias
 */
GRANT EXECUTE ON FUNCTION fn_consultar_categorias() TO rol_administrador;

/**
 * @brief Consultar el conjunto de hitos administrables.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Permite recuperar el listado administrativo sin SELECT directo
 * sobre el catálogo.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see fn_consultar_hitos
 */
GRANT EXECUTE ON FUNCTION fn_consultar_hitos() TO rol_administrador;

/**
 * @brief Consultar el detalle de un hito.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Identifica el hito por estado, municipio, parroquia y nombre para
 * recuperar su información administrativa.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see fn_consultar_hito
 */
GRANT EXECUTE ON FUNCTION fn_consultar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_administrador;

/**
 * @brief Consultar la ficha patrimonial como visitante.
 *
 * @role rol_visitante
 *
 * @privilege EXECUTE
 *
 * @details Habilita la lectura de la ficha del hito identificado. La rutina
 * filtra las rutas asociadas según su visibilidad; no autoriza consultar
 * rutas privadas de otros visitantes.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_ficha_hito
 */
GRANT EXECUTE ON FUNCTION fn_ficha_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_visitante;