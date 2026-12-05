-- ============================================================
/**
 * @file database/02_claves/inicio-sesion.sql
 * @author Sebastián Armas
 * @brief Integridad referencial de las sesiones web.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- 02_claves/inicio-sesion.sql · Responsable: Sebastián Armas
-- Tablas: sesion_web
-- Spec: specs/actors-commerce/actores-identidades/spec.md (sección 8, inicio de sesión)

SET search_path TO rutasvzla, public, extensions;

-- Al eliminar una cuenta se eliminan sus sesiones.
ALTER TABLE sesion_web
    ADD CONSTRAINT fk_sesion_web_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON DELETE CASCADE;
