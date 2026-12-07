-- ============================================================
/**
 * @file database/04_seguridad/credenciales-gestion.sql
 * @author Valeria Loreto
 * @brief Distribuye los privilegios de gestión de credenciales
 * digitales entre visitantes y actores validadores.
 * @spec SDD-AC-03
 *
 * @role rol_visitante, rol_comercio, rol_guia
 *
 * @privileges rol_visitante
 * 1. fn_mis_credenciales()
 * 2. fn_opciones_credencial()
 * 3. sp_adquirir_credencial(timestamp,numeric,integer,jsonb,integer,jsonb)
 * 4. sp_cancelar_credencial(varchar)
 *
 * @privileges rol_comercio, rol_guia
 * 1. fn_validar_credencial(varchar)
 * 2. sp_canjear_credencial(varchar)
 *
 * @pre Las rutinas de la fase 03 y los roles del esquema deben
 * existir.
 *
 * @details Separa la adquisición y cancelación desde V08 de la
 * validación y el canje por el comercio o guía. La autorización de
 * cada credencial se comprueba dentro de la rutina.
 *
 * @security Las concesiones no permiten administrar credenciales
 * arbitrarias ni modificar su estado mediante acceso directo. La
 * identidad del validador y la asociación con la credencial son
 * comprobaciones distintas del permiso EXECUTE.
 *
 * EXECUTE habilita la invocación de la firma indicada. No concede
 * privilegios directos sobre las tablas ni reemplaza las
 * comprobaciones internas de identidad, pertenencia o competencia.
 *
 * @see database/00_esquema.sql
 *
 * @see database/03_reglas/credenciales-gestion.sql
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Permite consultar las credenciales propias y las opciones
 * para adquirirlas.
 *
 * @role rol_visitante
 *
 * @privilege EXECUTE
 *
 * @details fn_mis_credenciales() filtra mediante adquiere y la
 * identidad del visitante; incluye el estado efectivo de cada
 * credencial. fn_opciones_credencial() devuelve destinos, validadores
 * y promociones para preparar la adquisición.
 *
 * @security La rutina resuelve la identidad mediante
 * fn_visitante_actual(); el rol por sí solo no acredita la identidad
 * de la cuenta.
 *
 * @see fn_mis_credenciales
 *
 * @see fn_opciones_credencial
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_mis_credenciales(), rutasvzla.fn_opciones_credencial() TO rol_visitante;

/**
 * @brief Habilita la adquisición de una credencial digital.
 *
 * @role rol_visitante
 *
 * @privilege EXECUTE
 *
 * @details El procedimiento recibe la fecha programada, monto,
 * cantidad de beneficiarios, destino, validador y experiencia
 * opcional. El código generado es un parámetro OUT y no integra la
 * firma de identidad empleada por GRANT. La rutina valida la fecha,
 * horario y condiciones de la experiencia cuando corresponde.
 *
 * @security La rutina resuelve la identidad mediante
 * fn_visitante_actual(); el rol por sí solo no acredita la identidad
 * de la cuenta. La concesión no permite eludir las restricciones de
 * adquisición.
 *
 * @see sp_adquirir_credencial
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_adquirir_credencial(timestamp,numeric,integer,jsonb,integer,jsonb) TO rol_visitante;

/**
 * @brief Habilita la cancelación de una credencial propia.
 *
 * @role rol_visitante
 *
 * @privilege EXECUTE
 *
 * @details La firma recibe el código de credencial. El procedimiento
 * verifica su relación con el visitante mediante adquiere, bloquea la
 * credencial y comprueba que permanezca emitida y no vencida antes de
 * cambiar su estado.
 *
 * @security La rutina resuelve la identidad mediante
 * fn_visitante_actual(); el rol por sí solo no acredita la identidad
 * de la cuenta. Conocer el código no basta para cancelar una
 * credencial ajena.
 *
 * @see sp_cancelar_credencial
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_cancelar_credencial(varchar) TO rol_visitante;

/**
 * @brief Permite consultar el resultado de la validación de una
 * credencial.
 *
 * @role rol_comercio, rol_guia
 *
 * @privilege EXECUTE
 *
 * @details El comercio o guía presenta el código de la credencial. La
 * función resuelve el actor según el rol efectivo, consulta el estado
 * y la asociación valida, y devuelve el resultado de las
 * comprobaciones en JSONB.
 *
 * @security La identidad del actor y su relación con el registro se
 * comprueban en la rutina; no se concede permiso de modificación de
 * estado por esta firma.
 *
 * @see fn_validar_credencial
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_validar_credencial(varchar) TO rol_comercio, rol_guia;

/**
 * @brief Permite efectuar el canje de una credencial válida.
 *
 * @role rol_comercio, rol_guia
 *
 * @privilege EXECUTE
 *
 * @details El procedimiento bloquea la credencial, llama a
 * fn_validar_credencial() y solo intenta actualizar el estado cuando
 * el resultado permite el canje. La respuesta JSONB es OUT y no forma
 * parte de la firma de identidad.
 *
 * @security El permiso no habilita el canje por un actor distinto del
 * validador autorizado. La comprobación y actualización permanecen en
 * la transacción del invocador.
 *
 * @see sp_canjear_credencial
 *
 * @see fn_validar_credencial
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_canjear_credencial(varchar) TO rol_comercio, rol_guia;