-- ============================================================
/**
 * @file database/01_tablas/inicio-sesion.sql
 * @author Sebastián Armas
 * @brief Tabla técnica de sesiones revocables por dispositivo (HU-08).
 * @spec SDD-AC-01
 *
 * @tables
 * 1. sesion_web
 *
 * @note Las claves foráneas se incorporan en la fase 02.
 * Las comprobaciones entre relaciones se completan en la fase 03.
 * Los privilegios se definen en la fase 04.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 * @details Prioriza rutasvzla, seguido de public y extensions para los objetos compartidos
 * y de extensiones.
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog y pg_temp.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Una sesión por inicio de sesión: cuenta, rol derivado, vigencia y revocación.
 *
 * @details UUID por sesión; CHECK de rol y vencimiento posterior a emisión. Duración de 30
 * minutos, rol derivado y revocación por dispositivo se implementan en rutinas (acuerdos
 * 02/12/2026, sección 8). No pertenece al modelo académico.
 *
 * @security La cookie firmada se valida contra el gestor; no almacena contraseñas ni el
 * token firmado.
 */
CREATE TABLE sesion_web (
    id_sesion uuid NOT NULL DEFAULT gen_random_uuid(),
    id_cuenta integer NOT NULL,
    rol varchar(30) NOT NULL,
    emitida timestamptz NOT NULL,
    expira timestamptz NOT NULL,
    revocada timestamptz,

    CONSTRAINT pk_sesion_web PRIMARY KEY (id_sesion),
    CONSTRAINT ck_sesion_web_rol CHECK (rol IN ('rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                                'rol_funcionario', 'rol_administrador')),
    CONSTRAINT ck_sesion_web_vigencia CHECK (expira > emitida)
);
