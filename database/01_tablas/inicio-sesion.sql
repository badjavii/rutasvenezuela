-- ============================================================
/**
 * @file database/01_tablas/inicio-sesion.sql
 * @author Sebastián Armas
 * @brief Tabla técnica de sesiones web revocables por dispositivo (HU-08).
 * @note No es una relación del modelo académico: es el registro de sesiones que piden
 *       los acuerdos de login del 02/12/2026 para revocar una sesión copiada.
 */
-- ============================================================

-- 01_tablas/inicio-sesion.sql · Responsable: Sebastián Armas
-- Tablas: sesion_web
-- Spec: specs/actors-commerce/actores-identidades/spec.md (sección 8, inicio de sesión)

SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Una sesión por inicio de sesión: cuenta, rol derivado, vigencia y revocación.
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
