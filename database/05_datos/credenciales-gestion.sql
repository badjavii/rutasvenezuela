-- ============================================================
/**
 * @file database/05_datos/credenciales-gestion.sql
 *
 * @brief Prepara una reserva de hito para V08 y V10.
 *
 * @spec SDD-AC-03
 *
 * @dataset Una credencial emitida, dos beneficiarios, monto 20 y un
 * guía validador.
 *
 * @source Reserva ficticia; el código y el monto no representan una
 * transacción comercial real.
 *
 * @dependencies demo-dependencias-sebastian.sql (DEMO-S-V1),
 * guias-contrataciones.sql (RTN-DEMO-001 / LIC-CCS-101),
 * patrimonio-hitos.sql (Centro histórico de demostración).
 *
 * @tables credencial_digital, adquiere, reserva_hito, valida
 *
 * @pre Ejecutar mediante build.sql, después de las fases 01 a 04 y en
 * el orden de carga definido allí, con los privilegios de construcción.
 *
 * @details La fecha se calcula como el día siguiente a la carga, a las
 * 10:00 en Caracas, para disponer de una reserva futura al construir el
 * entorno. No está asociada a una promoción en este archivo.
 *
 * @security No contiene contraseñas ni crea cuentas: resuelve el
 * identificador del guía a partir de cuenta_guia.
 *
 * @transaction La carga participa en la transacción de build.sql. Las
 * restricciones inmediatas se aplican durante las escrituras; las
 * diferidas inicialmente se comprueban al confirmar, salvo SET
 * CONSTRAINTS.
 *
 * @note Las cláusulas ON CONFLICT evitan reinserciones en conflicto;
 * una ejecución posterior no reprograma la fecha de una credencial ya
 * existente. Omitir conflictos no equivale a reparar relaciones
 * ausentes o incorrectas.
 *
 * @see specs/actors-commerce/credenciales-gestion/spec.md
 *
 * @see database/build.sql
 *
 * @see database/03_reglas/credenciales-gestion.sql
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la carga de datos.
 *
 * @details Prioriza rutasvzla para resolver los objetos no calificados.
 * Los demás esquemas conservan el orden indicado: rutasvzla, pg_temp.
 * SET configura la búsqueda de la sesión; si la transacción confirma,
 * puede persistir hasta otra modificación.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza. Esta sentencia no modifica el search_path fijado dentro de
 * las rutinas.
 */
SET search_path TO rutasvzla, pg_temp;

/**
 * @brief Registro de la reserva inicial.
 *
 * @details Calcula el día siguiente a CURRENT_TIMESTAMP en
 * America/Caracas y fija las 10:00. La reserva nace emitida, con dos
 * beneficiarios y monto abonado de 20.
 *
 * La fecha civil se obtiene en America/Caracas antes de sumar un día y
 * combinarla con TIME. ON CONFLICT conserva la fecha, monto y estado
 * previos si el código ya existe.
 *
 * @see credencial_digital
 */
INSERT INTO credencial_digital
    (codigo_credencial, fecha_hora_programada, monto_abonado, cantidad_beneficiarios, estado_credencial)
VALUES ('DEMO-V-CRED-01', ((CURRENT_TIMESTAMP AT TIME ZONE 'America/Caracas')::date + 1) + TIME '10:00',
        20, 2, 'emitido')
ON CONFLICT (codigo_credencial) DO NOTHING;

/**
 * @brief Titular de la credencial.
 *
 * @details Asocia la reserva con el visitante DEMO-S-V1, ya creado por
 * la carga de apoyo de Sebastián.
 *
 * La asociación vincula el documento del titular con el código de la
 * credencial. El documento no procede de una sesión en esta carga de
 * construcción.
 *
 * @see adquiere
 */
INSERT INTO adquiere (codigo_credencial, cedula_pasaporte)
VALUES ('DEMO-V-CRED-01', 'DEMO-S-V1') ON CONFLICT DO NOTHING;

/**
 * @brief Destino de libre acceso.
 *
 * @details Identifica el Centro histórico de demostración mediante su
 * clave territorial completa; no se crea un destino comercial.
 *
 * El destino se referencia por estado, municipio, parroquia y nombre de
 * hito. Se reutiliza el hito previamente poblado; no se registra una
 * promoción ni una reserva comercial.
 *
 * @see reserva_hito
 */
INSERT INTO reserva_hito (codigo_credencial, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
VALUES ('DEMO-V-CRED-01', 'Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración')
ON CONFLICT DO NOTHING;

/**
 * @brief Validador de la reserva.
 *
 * @details Recupera el id_cuenta de la clave compuesta RTN-DEMO-001 y
 * LIC-CCS-101. El INSERT SELECT requiere que exista esa asociación; si
 * no existe, no inserta fila y las restricciones correspondientes
 * pueden impedir confirmar.
 *
 * Se usa el identificador generado de la cuenta del guía y no un entero
 * fijo. La comprobación de vigencia y la autorización del canje
 * corresponden a las rutinas de la fase 03.
 *
 * @see valida
 *
 * @see fn_validar_credencial
 *
 * @see sp_canjear_credencial
 */
INSERT INTO valida (codigo_credencial, id_cuenta)
SELECT 'DEMO-V-CRED-01', id_cuenta FROM cuenta_guia
WHERE rtn='RTN-DEMO-001' AND codigo_licencia='LIC-CCS-101'
ON CONFLICT DO NOTHING;