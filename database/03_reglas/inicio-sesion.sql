-- ============================================================
/**
 * @file database/03_reglas/inicio-sesion.sql
 * @author Sebastián Armas
 * @brief Iniciar sesión (HU-08), validar y cerrar sesiones por dispositivo.
 * @note Acuerdos de login y sesión del 02/12/2026 (docs/development/security.md).
 * @spec SDD-AC-01
 */
-- ============================================================

-- 03_reglas/inicio-sesion.sql · Responsable: Sebastián Armas
-- Spec: specs/actors-commerce/actores-identidades/spec.md (sección 8, inicio de sesión)
-- Solo rol_autenticacion ejecuta estas rutinas (04_seguridad/inicio-sesion.sql): la
-- aplicación las llama antes de tener una sesión, sin privilegios de ningún actor.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------
-- HU-08, criterios 1 y 3: el tipo de identificador de V01 dice en qué relación CUENTA
-- buscar, y el rol es el de esa relación (RR-61). Una persona con varios roles tiene
-- una cuenta por rol y entra con la del rol que va a usar. La cuenta del guía
-- se localiza por la clave compuesta (RTN, código de licencia).
-- Criterio 2: cualquier fallo da el mismo error, sin decir qué no coincidió.
-- ------------------------------------------------------------
/**
 * @brief Comprueba las credenciales y registra una nueva sesión por dispositivo.
 * @spec SDD-AC-01
 * @param p_tipo Tipo del actor o elemento (VARCHAR).
 * @param p_identificador Identificador de acceso (VARCHAR).
 * @param p_contrasena Contraseña recibida; no registrar su valor (TEXT).
 * @param p_licencia Código de licencia (VARCHAR DEFAULT NULL).
 * @return TABLE (id_sesion UUID, id_cuenta INTEGER, rol VARCHAR, expira TIMESTAMPTZ).
 * Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: cuenta, cuenta_visitante, cuenta_guia, cuenta_comercio,
 * cuenta_ente_publico, cuenta_funcionario, cuenta_administrador, sesion_web. Escrituras
 * declaradas: DELETE FROM sesion_web; INSERT INTO sesion_web.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception invalid_password El identificador o la contraseña no coinciden..
 *
 * @note Documentación previa conservada:
 * param[in] p_tipo visitante, guia, comercio, ente, funcionario o administrador.
 * param[in] p_identificador Cédula o pasaporte, RTN, RIF o cédula, según el tipo.
 * param[in] p_contrasena Contraseña en claro; se compara con el hash bcrypt de CUENTA.
 * param[in] p_licencia Código de licencia obligatorio para el guía.
 * return Resultado de tipo TABLE (id_sesion UUID, id_cuenta INTEGER, rol VARCHAR, expira
 * TIMESTAMPTZ).
 * throws 28P01: el identificador o la contraseña no coinciden, o coinciden varias cuentas.
 * security Nunca devuelve el hash. Solo la ejecuta rol_autenticacion.
 * transaction Participa en la transacción del invocador.
 */
CREATE FUNCTION fn_iniciar_sesion(p_tipo VARCHAR, p_identificador VARCHAR, p_contrasena TEXT, p_licencia VARCHAR DEFAULT NULL)
RETURNS TABLE (id_sesion UUID, id_cuenta INTEGER, rol VARCHAR, expira TIMESTAMPTZ)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
#variable_conflict use_column
DECLARE
    v_rol VARCHAR(30);
    v_candidata RECORD;
    v_cuentas INTEGER[] := ARRAY[]::INTEGER[];
    v_hay_candidatas BOOLEAN := false;
BEGIN
    v_rol := CASE p_tipo
                 WHEN 'visitante' THEN 'rol_visitante'
                 WHEN 'guia' THEN 'rol_guia'
                 WHEN 'comercio' THEN 'rol_comercio'
                 WHEN 'ente' THEN 'rol_ente'
                 WHEN 'funcionario' THEN 'rol_funcionario'
                 WHEN 'administrador' THEN 'rol_administrador'
             END;
    IF v_rol IS NOT NULL AND p_identificador IS NOT NULL AND p_contrasena IS NOT NULL THEN
        FOR v_candidata IN
            SELECT c.id_cuenta, c.contrasena
            FROM cuenta c
            WHERE c.id_cuenta IN (
                SELECT a.id_cuenta FROM cuenta_visitante a
                WHERE p_tipo = 'visitante' AND a.cedula_pasaporte = p_identificador
                UNION ALL
                SELECT a.id_cuenta FROM cuenta_guia a WHERE p_tipo = 'guia' AND a.rtn = p_identificador
                    AND btrim(p_licencia) <> '' AND a.codigo_licencia = p_licencia
                UNION ALL
                SELECT a.id_cuenta FROM cuenta_comercio a
                WHERE p_tipo = 'comercio' AND a.rif_juridico = p_identificador
                UNION ALL
                SELECT a.id_cuenta FROM cuenta_ente_publico a
                WHERE p_tipo = 'ente' AND a.rif_institucional = p_identificador
                UNION ALL
                SELECT a.id_cuenta FROM cuenta_funcionario a
                WHERE p_tipo = 'funcionario' AND a.cedula_funcionario = p_identificador
                UNION ALL
                SELECT a.id_cuenta FROM cuenta_administrador a
                WHERE p_tipo = 'administrador' AND a.cedula_admin = p_identificador)
        LOOP
            v_hay_candidatas := true;
            IF extensions.crypt(p_contrasena, v_candidata.contrasena) = v_candidata.contrasena THEN
                v_cuentas := v_cuentas || v_candidata.id_cuenta;
            END IF;
        END LOOP;
    END IF;
    IF NOT v_hay_candidatas THEN
        -- Calcular un hash igual de costoso, para que el tiempo de respuesta no revele
        -- si el identificador existe.
        PERFORM extensions.crypt(coalesce(p_contrasena, ''), extensions.gen_salt('bf', 10));
    END IF;
    IF cardinality(v_cuentas) <> 1 THEN
        RAISE EXCEPTION 'El identificador o la contraseña no coinciden.' USING ERRCODE = 'invalid_password';
    END IF;

    -- Las sesiones vencidas hace más de un día ya no sirven ni para auditar el cierre.
    DELETE FROM sesion_web s WHERE s.expira < now() - interval '1 day';
    RETURN QUERY
        INSERT INTO sesion_web AS s (id_cuenta, rol, emitida, expira)
        VALUES (v_cuentas[1], v_rol, now(), now() + interval '30 minutes')
        RETURNING s.id_sesion, s.id_cuenta, s.rol, s.expira;
END;
$$;

-- ------------------------------------------
-- Una sesión vale si no se cerró, no venció y su cuenta sigue siendo del actor con el
-- que entró. Si no vale, no devuelve filas.
-- ------------------------------------------------------------
/**
 * @brief Consulta la sesión vigente y devuelve su cuenta, rol y vencimiento.
 * @spec SDD-AC-01
 * @param p_id_sesion UUID de la sesión (UUID).
 * @return TABLE (id_cuenta INTEGER, rol VARCHAR, expira TIMESTAMPTZ). Resultado según los
 * parámetros de la rutina.
 * @details Orígenes consultados: sesion_web, cuenta_visitante, cuenta_guia, cuenta_comercio,
 * cuenta_ente_publico, cuenta_funcionario, cuenta_administrador.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 *
 * @note Documentación previa conservada:
 * param[in] p_id_sesion Identificador de la sesión, leído de la cookie ya verificada.
 * return Resultado de tipo TABLE (id_cuenta INTEGER, rol VARCHAR, expira TIMESTAMPTZ); vacío
 * si no vale.
 * security Solo la ejecuta rol_autenticacion.
 */
CREATE FUNCTION fn_validar_sesion(p_id_sesion UUID)
RETURNS TABLE (id_cuenta INTEGER, rol VARCHAR, expira TIMESTAMPTZ)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
#variable_conflict use_column
BEGIN
    RETURN QUERY
        SELECT s.id_cuenta, s.rol, s.expira
        FROM sesion_web s
        WHERE s.id_sesion = p_id_sesion
          AND s.revocada IS NULL
          AND s.expira > now()
          AND CASE s.rol
                  WHEN 'rol_visitante' THEN EXISTS (SELECT 1 FROM cuenta_visitante a WHERE a.id_cuenta = s.id_cuenta)
                  WHEN 'rol_guia' THEN EXISTS (SELECT 1 FROM cuenta_guia a WHERE a.id_cuenta = s.id_cuenta)
                  WHEN 'rol_comercio' THEN EXISTS (SELECT 1 FROM cuenta_comercio a WHERE a.id_cuenta = s.id_cuenta)
                  WHEN 'rol_ente' THEN EXISTS (SELECT 1 FROM cuenta_ente_publico a WHERE a.id_cuenta = s.id_cuenta)
                  WHEN 'rol_funcionario' THEN EXISTS (SELECT 1 FROM cuenta_funcionario a WHERE a.id_cuenta = s.id_cuenta)
                  WHEN 'rol_administrador' THEN EXISTS (SELECT 1 FROM cuenta_administrador a WHERE a.id_cuenta = s.id_cuenta)
                  ELSE false
              END;
END;
$$;

-- ------------------------------------------
-- Cierre por dispositivo: revoca solo esta sesión. Cerrar una sesión ya cerrada o que
-- no existe no hace nada y no falla, para no revelar cuáles existen.
-- ------------------------------------------------------------
/**
 * @brief Revoca la sesión indicada sin cerrar las restantes sesiones de la cuenta.
 * @spec SDD-AC-01
 * @param p_id_sesion UUID de la sesión (UUID).
 * @details Escrituras declaradas: UPDATE sesion_web.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 *
 * @note Documentación previa conservada:
 * param[in] p_id_sesion Identificador de la sesión que se cierra.
 * security Solo la ejecuta rol_autenticacion.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_cerrar_sesion(p_id_sesion UUID)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    UPDATE sesion_web SET revocada = now() WHERE id_sesion = p_id_sesion AND revocada IS NULL;
END;
$$;
