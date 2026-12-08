-- ============================================================
/**
 * @file database/03_reglas/inicio-sesion.sql
 * @author Sebastián Armas
 * @brief Autenticación, validación y cierre de sesiones por dispositivo.
 * @spec SDD-AC-01
 * @see specs/actors-commerce/actores-identidades/spec.md (sección 8)
 * @see docs/development/security.md
 *
 * @functions
 * 1. fn_iniciar_sesion
 * 2. fn_validar_sesion
 *
 * @procedures
 * 1. sp_cerrar_sesion
 *
 * @security Solo rol_autenticacion recibe EXECUTE sobre estas rutinas
 * (04_seguridad/inicio-sesion.sql); no requiere asumir roles de actor.
 * @note Conserva los acuerdos de autenticación y sesión del 02/12/2026.
 */
-- ============================================================

-- Configurar la ruta de búsqueda de la sesión de construcción.
SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------------------------
-- Qué hace: Comprueba identificador y contraseña (bcrypt) y crea una sesión de 30 minutos.
/**
 * @brief Comprueba las credenciales y crea una sesión individual de 30 minutos.
 * @spec SDD-AC-01
 * @hu HU-08, criterios 1, 2 y 3.
 * @restriction RR-61
 *
 * @param[in] p_tipo Tipo de actor: visitante, guia, comercio, ente,
 * funcionario o administrador.
 * @param[in] p_identificador Cédula, pasaporte, RTN o RIF según el actor.
 * @param[in] p_contrasena Contraseña en claro recibida para comprobar el hash
 * almacenado; no debe registrarse en logs.
 * @param[in] p_licencia Código de licencia obligatorio para el guía;
 * para los demás actores no interviene en la búsqueda.
 *
 * @return TABLE (id_sesion UUID, id_cuenta INTEGER, rol VARCHAR,
 * expira TIMESTAMPTZ); identifica la nueva sesión, su cuenta, rol y vencimiento.
 *
 * @details Selecciona las cuentas candidatas según el actor y comprueba su
 * contraseña con crypt. Para el guía utiliza RTN y código de licencia.
 * Exige exactamente una cuenta con credenciales válidas y registra una nueva
 * sesión sin revocar las demás sesiones de la cuenta.
 * @exception 28P01 (invalid_password): tipo o credenciales inválidos,
 * ninguna cuenta válida o más de una cuenta con credenciales coincidentes.
 * @security Solo rol_autenticacion recibe EXECUTE. SECURITY DEFINER con
 * search_path fijo en rutasvzla, pg_temp. No devuelve hashes y unifica
 * el error de credenciales; el hash auxiliar reduce diferencias de tiempo
 * cuando no existen candidatas, sin garantizar tiempo constante.
 * @transaction Participa en la transacción del invocador.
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
    -- Determinar el rol funcional según el tipo de actor seleccionado en V01.
    v_rol := CASE p_tipo
                 WHEN 'visitante' THEN 'rol_visitante'
                 WHEN 'guia' THEN 'rol_guia'
                 WHEN 'comercio' THEN 'rol_comercio'
                 WHEN 'ente' THEN 'rol_ente'
                 WHEN 'funcionario' THEN 'rol_funcionario'
                 WHEN 'administrador' THEN 'rol_administrador'
             END;

    -- Buscar las cuentas del actor y conservar las que validan la contraseña.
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

    -- Reducir diferencias de tiempo cuando no se encuentra ninguna cuenta candidata.
    IF NOT v_hay_candidatas THEN
        PERFORM extensions.crypt(coalesce(p_contrasena, ''), extensions.gen_salt('bf', 10));
    END IF;

    -- Rechazar las credenciales inválidas o ambiguas con el mismo mensaje.
    IF cardinality(v_cuentas) <> 1 THEN
        RAISE EXCEPTION 'El identificador o la contraseña no coinciden.' USING ERRCODE = 'invalid_password';
    END IF;

    -- Depurar las sesiones vencidas hace más de un día.
    DELETE FROM sesion_web s WHERE s.expira < now() - interval '1 day';

    -- Emitir una sesión independiente con vigencia de 30 minutos.
    RETURN QUERY
        INSERT INTO sesion_web AS s (id_cuenta, rol, emitida, expira)
        VALUES (v_cuentas[1], v_rol, now(), now() + interval '30 minutes')
        RETURNING s.id_sesion, s.id_cuenta, s.rol, s.expira;
END;
$$;

-- ------------------------------------------------------------
-- Qué hace: Dice si una sesión sigue vigente y devuelve su cuenta y su rol.
/**
 * @brief Comprueba la vigencia de una sesión y la pertenencia de su cuenta al rol.
 * @spec SDD-AC-01
 *
 * @param[in] p_id_sesion Identificador UUID de la sesión, obtenido por la
 * aplicación de la cookie previamente verificada.
 *
 * @return TABLE (id_cuenta INTEGER, rol VARCHAR, expira TIMESTAMPTZ);
 * devuelve los datos de la sesión válida o un conjunto vacío si no es válida.
 *
 * @details Comprueba que la sesión exista, no esté revocada, no haya vencido
 * y que la cuenta continúe asociada al actor correspondiente a su rol.
 * No renueva su vencimiento ni modifica registros.
 * @security Solo rol_autenticacion recibe EXECUTE. SECURITY DEFINER con
 * search_path fijo en rutasvzla, pg_temp. La firma de la cookie se verifica
 * en la capa de aplicación, no en esta función.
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
    -- Recuperar únicamente sesiones vigentes cuya cuenta conserve su rol.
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

-- ------------------------------------------------------------
-- Qué hace: Revoca una sesión (cerrar sesión) sin tocar las de otros dispositivos.
/**
 * @brief Revoca una sesión individual sin cerrar las demás sesiones de la cuenta.
 * @spec SDD-AC-01
 *
 * @param[in] p_id_sesion Identificador UUID de la sesión que se desea cerrar.
 *
 * @details Registra la fecha de revocación únicamente si la sesión existe
 * y todavía no ha sido revocada. Repetir el cierre o indicar una sesión
 * inexistente no modifica registros ni produce un error específico.
 * @security Solo rol_autenticacion recibe EXECUTE. SECURITY DEFINER con
 * search_path fijo en rutasvzla, pg_temp. El procedimiento no comprueba
 * por sí mismo la titularidad del UUID recibido.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_cerrar_sesion(p_id_sesion UUID)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Revocar únicamente la sesión indicada y conservar las demás.
    UPDATE sesion_web SET revocada = now() WHERE id_sesion = p_id_sesion AND revocada IS NULL;
END;
$$;