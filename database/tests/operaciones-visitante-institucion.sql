-- ============================================================
/**
 * @file database/tests/operaciones-visitante-institucion.sql
 *
 * @author Javier Otero
 *
 * @brief Verifica operaciones integradas del visitante, funcionario y
 * ente institucional (HU-01, HU-22, HU-19, HU-20, HU-36, RP-1 y VA-4).
 *
 * @spec SDD-TP-01, SDD-TP-02, SDD-TP-08
 *
 * @test Verifica operaciones integradas del visitante, funcionario y
 * ente institucional (HU-01, HU-22, HU-19, HU-20, HU-36, RP-1 y VA-4).
 *
 * @scenario Crea dos municipios, tres hitos, dos rutas de distinta
 * visibilidad y cuatro recorridos de dos visitantes. Publica reseñas,
 * reporta una incidencia, verifica y prorroga como funcionario
 * competente, consulta el semáforo y el reporte de conservación y
 * cierra la incidencia.
 *
 * @expected Se preserva la privacidad de rutas y recorridos, se
 * rechazan duplicados y objetivos inválidos, una incidencia crítica
 * activa cambia el semáforo a rojo y el reporte institucional excluye
 * territorio ajeno. El cierre repetido se rechaza.
 *
 * @fixture fixtures/hitos-prueba.sql
 *
 * @restriction RR-100
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres. La sesión de prueba debe tener autorización para
 * adoptar los logins técnicos y roles indicados.
 *
 * @details Los casos negativos emplean subbloques EXCEPTION para
 * revertir los cambios del intento rechazado. Los manejadores verifican
 * el tipo de error y, cuando se indica, el mensaje o la restricción
 * específica. Las condiciones IF y las aserciones del script definen
 * las comprobaciones efectivas.
 *
 * @security La preparación directa se realiza bajo rv_owner; las
 * operaciones protegidas se ejecutan con los roles de aplicación y el
 * contexto app.id_cuenta. Los cambios de SESSION AUTHORIZATION simulan
 * identidades SQL, no conexiones independientes.
 *
 * @transaction Las transacciones se revierten. SET CONSTRAINTS ALL
 * IMMEDIATE adelanta la comprobación de las restricciones diferidas
 * pendientes en los puntos expresos; ROLLBACK no sustituye esa
 * comprobación.
 *
 * @note Las llamadas se realizan secuencialmente con identidades de
 * ensayo y no prueban concurrencia. La prueba de RP-1 comprueba
 * resultados agregados y un municipio ajeno, no inspecciona
 * directamente las políticas RLS.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/evaluaciones-publicacion/spec.md
 *
 * @see database/03_reglas/evaluaciones-publicacion.sql
 *
 * @see specs/territory-heritage/incidencias-gestion/spec.md
 *
 * @see database/03_reglas/incidencias-gestion.sql
 *
 * @see specs/territory-heritage/reportes-conservacion/spec.md
 *
 * @see database/03_reglas/reportes-conservacion.sql
 *
 * @see specs/territory-heritage/reportes-seguridad-rutas/spec.md
 *
 * @see database/03_reglas/reportes-seguridad-rutas.sql
 *
 * @see docs/development/security.md
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar una transacción de ensayo.
 *
 * @details Delimita los datos y ajustes de la prueba para revertirlos
 * sin confirmar los cambios.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y mantiene el orden indicado en la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Reservar CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;

/**
 * @brief Preparar territorio y actores de dos ámbitos.
 *
 * @details A contiene H1 y H2 y B contiene H3. La institución y su
 * funcionario solo tienen competencia en A; se crean dos cuentas de
 * visitante independientes.
 */
INSERT INTO estado VALUES ('TEST OPERACIONES');
INSERT INTO municipio VALUES ('TEST OPERACIONES','A'),('TEST OPERACIONES','B');

/**
 * @brief Incluir fixtures/hitos-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/hitos-prueba.sql
SELECT pg_temp.crear_hitos('TEST OPERACIONES','A','P','H1','H2');
SELECT pg_temp.crear_hitos('TEST OPERACIONES','B','P','H3');
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS visitor_id \gset
INSERT INTO visitante VALUES ('TEST-OP-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
INSERT INTO cuenta_visitante VALUES ('TEST-OP-V',:visitor_id);
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS other_id \gset
INSERT INTO visitante VALUES ('TEST-OP-OTHER','Otro','Apellido','Venezuela','Español','000','O+','Ninguna');
INSERT INTO cuenta_visitante VALUES ('TEST-OP-OTHER',:other_id);
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS entity_id \gset
INSERT INTO ente_publico VALUES ('TEST-OP-E','Ente operativo','municipal','Enlace','Decreto');
INSERT INTO cuenta_ente_publico VALUES ('TEST-OP-E',:entity_id);
INSERT INTO competencia VALUES ('TEST-OP-E','TEST OPERACIONES','A');
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS official_id \gset
INSERT INTO funcionario VALUES ('TEST-OP-F','Funcionario','Cargo');
INSERT INTO cuenta_funcionario VALUES ('TEST-OP-F',:official_id);
INSERT INTO pertenece_a VALUES ('TEST-OP-F','TEST-OP-E');

/**
 * @brief Preparar rutas de diferente visibilidad.
 *
 * @details R1 es fija y R2 es dinámica privada de TEST-OP-OTHER. El
 * producto de unnest y VALUES construye dos hitos ordenados para cada
 * ruta.
 */
INSERT INTO ruta_turistica VALUES ('TEST OPERACIONES','A','R1',60,'08:00','baja'),('TEST OPERACIONES','A','R2',NULL,NULL,NULL);
INSERT INTO ruta_fija VALUES ('TEST OPERACIONES','A','R1');
INSERT INTO ruta_dinamica VALUES ('TEST OPERACIONES','A','R2','privada','a pie');
INSERT INTO crea VALUES ('TEST OPERACIONES','A','R2','TEST-OP-OTHER');
INSERT INTO conforma SELECT 'TEST OPERACIONES','A',r,'TEST OPERACIONES','A','P',h,o
    FROM unnest(ARRAY['R1','R2']) AS r,(VALUES ('H1',1),('H2',2)) AS x(h,o);

/**
 * @brief Preparar el recorrido completado.
 *
 * @details Captura trip_id, lo asocia al visitante y a R1, registra los
 * pasos a las 08:15 y 08:30 y finaliza a las 09:00.
 */
INSERT INTO recorrido(fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido AS trip_id \gset
INSERT INTO realiza VALUES (:trip_id,'TEST-OP-V');
INSERT INTO sobre VALUES (:trip_id,'TEST OPERACIONES','A','R1');
INSERT INTO transita VALUES (:trip_id,'TEST OPERACIONES','A','P','H1','2026-11-28 08:15'),(:trip_id,'TEST OPERACIONES','A','P','H2','2026-11-28 08:30');
UPDATE recorrido SET fecha_hora_fin='2026-11-28 09:00',estado_recorrido='completado' WHERE id_recorrido=:trip_id;

/**
 * @brief Preparar recorridos abandonado, activo y ajeno para la
 * consulta de HU-22.
 */
INSERT INTO recorrido(fecha_hora_inicio) VALUES ('2026-11-29 08:00') RETURNING id_recorrido AS abandoned_id \gset
INSERT INTO realiza VALUES (:abandoned_id,'TEST-OP-V');
INSERT INTO sobre VALUES (:abandoned_id,'TEST OPERACIONES','A','R1');
INSERT INTO transita VALUES (:abandoned_id,'TEST OPERACIONES','A','P','H1','2026-11-29 08:15');
UPDATE recorrido SET fecha_hora_fin='2026-11-29 09:00',estado_recorrido='abandonado' WHERE id_recorrido=:abandoned_id;
INSERT INTO recorrido(fecha_hora_inicio) VALUES ('2026-11-30 08:00') RETURNING id_recorrido AS active_id \gset
INSERT INTO realiza VALUES (:active_id,'TEST-OP-V');
INSERT INTO sobre VALUES (:active_id,'TEST OPERACIONES','A','R1');
INSERT INTO recorrido(fecha_hora_inicio) VALUES ('2026-11-30 08:00') RETURNING id_recorrido AS foreign_id \gset
INSERT INTO realiza VALUES (:foreign_id,'TEST-OP-OTHER');
INSERT INTO sobre VALUES (:foreign_id,'TEST OPERACIONES','A','R1');

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;

/**
 * @brief Restablecer la comprobación diferida.
 *
 * @details Permite preparar relaciones sujetas a restricciones
 * diferibles antes de la próxima verificación explícita.
 */
SET CONSTRAINTS ALL DEFERRED;

/**
 * @brief Transferir identificadores al contexto de ensayo.
 *
 * @details Las variables psql capturadas mediante RETURNING se guardan
 * en parámetros personalizados locales a la transacción para
 * recuperarlos con current_setting dentro de DO.
 */
SELECT set_config('test.abandoned', :'abandoned_id', true);
SELECT set_config('test.active', :'active_id', true);
SELECT set_config('test.foreign', :'foreign_id', true);
SELECT set_config('test.trip', :'trip_id', true);
RESET ROLE;

/**
 * @brief Adoptar la identidad técnica app_rv.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv;

/**
 * @brief Adoptar rol_visitante para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_visitante;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'visitor_id', true);

/**
 * @brief Comprobar ficha, publicación y semáforo inicial.
 *
 * @details La ficha H1 solo muestra R1. Publica una reseña de ruta con
 * calificación 5 y seguridad 4 y una reseña de H1; rechaza duplicados
 * RR-100 y consulta de R2 privada.
 *
 * @expected Se genera código y el semáforo de R1 es verde.
 */
DO $$
DECLARE
    v_codigo VARCHAR;
    v_ficha JSONB;
BEGIN
    v_ficha := fn_ficha_hito('TEST OPERACIONES','A','P','H1');
    IF jsonb_array_length(v_ficha->'rutas') IS DISTINCT FROM 1 OR v_ficha->'rutas'->0->>'nombre_ruta' IS DISTINCT FROM 'R1' THEN
        RAISE EXCEPTION 'HU-01: expuso ruta privada ajena';
    END IF;
    CALL sp_publicar_evaluacion_ruta(current_setting('test.trip')::integer,'TEST OPERACIONES','A','R1',5,4,'Opinión de prueba',v_codigo);
    IF v_codigo IS NULL THEN RAISE EXCEPTION 'HU-22: falta código generado'; END IF;

    /**
     * @brief Caso negativo: Aceptó evaluación duplicada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-100:%.
     */
    BEGIN
        CALL sp_publicar_evaluacion_ruta(current_setting('test.trip')::integer,'TEST OPERACIONES','A','R1',4,4,'Duplicada',v_codigo);
        RAISE EXCEPTION 'Aceptó evaluación duplicada';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-100:%' THEN RAISE; END IF;
    END;
    CALL sp_publicar_evaluacion_hito(current_setting('test.trip')::integer,'TEST OPERACIONES','A','P','H1',4,4,'Hito',v_codigo);
    IF fn_seguridad_ruta('TEST OPERACIONES','A','R1')->>'nivel' <> 'verde' THEN
        RAISE EXCEPTION 'VA-4: promedio >= 4 sin incidencias debe ser verde';
    END IF;

    /**
     * @brief Caso negativo: Expuso ruta privada ajena.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found OR insufficient_privilege.
     */
    BEGIN
        PERFORM fn_seguridad_ruta('TEST OPERACIONES','A','R2');
        RAISE EXCEPTION 'Expuso ruta privada ajena';
    EXCEPTION WHEN no_data_found OR insufficient_privilege THEN NULL;
    END;
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'other_id', true);

/**
 * @brief Rechazar publicación sobre un recorrido ajeno.
 *
 * @details Cambia app.id_cuenta al otro visitante e intenta publicar
 * una reseña para el recorrido completado de TEST-OP-V.
 *
 * @expected insufficient_privilege.
 */
DO $$
DECLARE v_codigo VARCHAR;
BEGIN

    /**
     * @brief Caso negativo: Publicó evaluación de recorrido ajeno.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        CALL sp_publicar_evaluacion_hito(current_setting('test.trip')::integer,'TEST OPERACIONES','A','P','H2',5,5,'Ajena',v_codigo);
        RAISE EXCEPTION 'Publicó evaluación de recorrido ajeno';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'visitor_id', true);

/**
 * @brief Comprobar el catálogo de objetivos de evaluación (HU-22).
 *
 * @details Inspecciona los tres recorridos propios y excluye el ajeno.
 * Contrasta los códigos de reseña y elegibilidad de ruta e hitos del
 * recorrido completado, abandonado y en curso. Publica una reseña del
 * hito visitado en el abandonado y comprueba el cambio de elegibilidad.
 *
 * @expected No se admiten reseñas de ruta abandonada ni calificación 6.
 */
DO $$
DECLARE
    v_result JSONB;
    v_trip JSONB;
    v_codigo VARCHAR;
BEGIN
    v_result := fn_consultar_objetivos_evaluacion();
    IF jsonb_array_length(v_result) IS DISTINCT FROM 3 OR EXISTS (
        SELECT 1 FROM jsonb_array_elements(v_result) x
        WHERE (x->>'id_recorrido')::integer=current_setting('test.foreign')::integer
    ) THEN RAISE EXCEPTION 'HU-22: catálogo de recorridos propios incorrecto: %',v_result; END IF;
    SELECT x INTO v_trip FROM jsonb_array_elements(v_result) x
        WHERE (x->>'id_recorrido')::integer=current_setting('test.trip')::integer;
    IF v_trip->'ruta'->>'codigo_resena' IS NULL
        OR v_trip->'ruta'->>'elegible' IS DISTINCT FROM 'false'
        OR jsonb_array_length(v_trip->'hitos') IS DISTINCT FROM 2
        OR v_trip->'hitos'->0->>'codigo_resena' IS NULL
        OR v_trip->'hitos'->1->>'elegible' IS DISTINCT FROM 'true' THEN
        RAISE EXCEPTION 'HU-22: duplicados u objetivos incorrectos: %',v_trip;
    END IF;
    SELECT x INTO v_trip FROM jsonb_array_elements(v_result) x
        WHERE (x->>'id_recorrido')::integer=current_setting('test.abandoned')::integer;
    IF v_trip->'ruta'->>'elegible' IS DISTINCT FROM 'false'
        OR v_trip->'hitos'->0->>'elegible' IS DISTINCT FROM 'true' THEN
        RAISE EXCEPTION 'HU-22: recorrido abandonado incorrecto: %',v_trip;
    END IF;
    CALL sp_publicar_evaluacion_hito(current_setting('test.abandoned')::integer,'TEST OPERACIONES','A','P','H1',3,4,'Visita parcial',v_codigo);
    IF v_codigo IS NULL THEN RAISE EXCEPTION 'HU-22: falta código de hito abandonado'; END IF;
    SELECT x INTO v_trip FROM jsonb_array_elements(fn_consultar_objetivos_evaluacion()) x
        WHERE (x->>'id_recorrido')::integer=current_setting('test.abandoned')::integer;
    IF v_trip->'hitos'->0->>'codigo_resena' IS DISTINCT FROM v_codigo
        OR v_trip->'hitos'->0->>'elegible' IS DISTINCT FROM 'false' THEN
        RAISE EXCEPTION 'HU-22: publicación no reflejada en el catálogo';
    END IF;
    SELECT x INTO v_trip FROM jsonb_array_elements(v_result) x
        WHERE (x->>'id_recorrido')::integer=current_setting('test.active')::integer;
    IF v_trip->'ruta'->>'elegible' IS DISTINCT FROM 'false' THEN
        RAISE EXCEPTION 'HU-22: habilitó recorrido en curso';
    END IF;

    /**
     * @brief Caso negativo: HU-22: aceptó ruta abandonada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_publicar_evaluacion_ruta(current_setting('test.abandoned')::integer,'TEST OPERACIONES','A','R1',5,5,'No válida',v_codigo);
        RAISE EXCEPTION 'HU-22: aceptó ruta abandonada';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: HU-22: aceptó calificación inválida.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_publicar_evaluacion_hito(current_setting('test.trip')::integer,'TEST OPERACIONES','A','P','H2',6,4,'Fuera de rango',v_codigo);
        RAISE EXCEPTION 'HU-22: aceptó calificación inválida';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', '', true);

/**
 * @brief Rechazar consulta sin contexto de identidad.
 *
 * @details app.id_cuenta se vacía antes de invocar
 * fn_consultar_objetivos_evaluacion.
 *
 * @expected insufficient_privilege.
 */
DO $$
BEGIN

    /**
     * @brief Caso negativo: HU-22: catálogo sin identidad.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM fn_consultar_objetivos_evaluacion();
        RAISE EXCEPTION 'HU-22: catálogo sin identidad';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'visitor_id', true);

/**
 * @brief Comprobar el catálogo de objetivos de incidencias.
 *
 * @details El visitante debe poder identificar H1 en el JSONB de
 * objetivos, pero no consultar la gestión institucional.
 *
 * @expected H1 aparece y fn_detalle_incidencias_gestion se rechaza.
 */
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(fn_consultar_objetivos_incidencia()->'hitos') x
        WHERE x->>'nombre_estado'='TEST OPERACIONES' AND x->>'nombre_hito'='H1') THEN
        RAISE EXCEPTION 'HU-19: objetivo de reporte ausente';
    END IF;

    /**
     * @brief Caso negativo: HU-20: visitante pudo consultar gestión.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM fn_detalle_incidencias_gestion();
        RAISE EXCEPTION 'HU-20: visitante pudo consultar gestión';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;

/**
 * @brief Reportar: número generado y estado preliminar.
 */
CALL sp_reportar_incidencia((statement_timestamp() AT TIME ZONE 'America/Caracas')::timestamp,
    ((statement_timestamp() AT TIME ZONE 'America/Caracas')::date+3),
    'crítico','Prueba crítica','{"nombre_estado":"TEST OPERACIONES","nombre_municipio":"A","nombre_parroquia":"P","nombre_hito":"H1"}','[]',NULL) \gset
SELECT set_config('test.reporte', :'p_reporte', true);

/**
 * @brief Comprobar que una incidencia preliminar no altera el semáforo.
 *
 * @details La incidencia crítica recién reportada aún no se verifica.
 *
 * @expected Nivel verde.
 */
DO $$
BEGIN
    IF fn_seguridad_ruta('TEST OPERACIONES','A','R1')->>'nivel' <> 'verde' THEN
        RAISE EXCEPTION 'VA-4: preliminar no afecta semáforo';
    END IF;
END $$;

/**
 * @brief Adoptar rol_funcionario para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_funcionario;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'official_id', true);

/**
 * @brief Verificar y prorrogar la incidencia como funcionario
 * competente.
 *
 * @details Consulta el reporte preliminar, lo activa con severidad
 * crítica y rechaza una fecha inferior al plazo o una justificación en
 * blanco. La prórroga válida fija el día de Caracas más cinco.
 *
 * @expected El detalle contiene H1 y la fecha límite efectiva, sin la
 * clave id_cuenta.
 */
DO $$
DECLARE v_id INTEGER:=current_setting('test.reporte')::integer;
BEGIN
    IF NOT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=v_id AND estado_operativo='preliminar') THEN
        RAISE EXCEPTION 'Falta preliminar competente';
    END IF;
    CALL sp_verificar_incidencia(v_id,true,'crítico');

    /**
     * @brief Caso negativo: Aceptó prórroga no posterior.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_prorrogar_incidencia(v_id,((statement_timestamp() AT TIME ZONE 'America/Caracas')::date+2),'Fecha inferior');
        RAISE EXCEPTION 'Aceptó prórroga no posterior';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Aceptó prórroga sin justificación.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_prorrogar_incidencia(v_id,((statement_timestamp() AT TIME ZONE 'America/Caracas')::date+5),'  ');
        RAISE EXCEPTION 'Aceptó prórroga sin justificación';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    CALL sp_prorrogar_incidencia(v_id,((statement_timestamp() AT TIME ZONE 'America/Caracas')::date+5),'Prórroga válida');
    IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(fn_detalle_incidencias_gestion()) x
        WHERE (x->>'numero_reporte')::integer=v_id
          AND x->'hito'->>'nombre_hito'='H1'
          AND x->>'fecha_limite'=((statement_timestamp() AT TIME ZONE 'America/Caracas')::date+5)::text
          AND NOT (x ? 'id_cuenta')) THEN
        RAISE EXCEPTION 'HU-36: no devolvió objetivo y plazo efectivo';
    END IF;
END $$;

/**
 * @brief Adoptar rol_visitante para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_visitante;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'visitor_id', true);

/**
 * @brief Comprobar el semáforo después de verificar.
 *
 * @details Se restaura la identidad visitante y se consulta R1, ahora
 * afectada por una incidencia crítica activa.
 *
 * @expected Nivel rojo.
 */
DO $$
BEGIN
    IF fn_seguridad_ruta('TEST OPERACIONES','A','R1')->>'nivel' <> 'rojo' THEN
        RAISE EXCEPTION 'VA-4: no detectó incidencia crítica activa';
    END IF;
END $$;

/**
 * @brief Adoptar rol_ente para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_ente;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'entity_id', true);

/**
 * @brief Comprobar el reporte de conservación (RP-1).
 *
 * @details La cuenta de ente solo debe consultar A. Los agregados sin
 * filtros comprueban dos hitos disponibles, una incidencia activa y una
 * crítica; al filtrar B se exige cero disponibles.
 *
 * @expected No se incluyen hitos del municipio fuera de competencia.
 */
DO $$
DECLARE v_resultado JSONB;
BEGIN
    IF fn_consultar_territorio_conservacion() IS DISTINCT FROM '[{"nombre_estado":"TEST OPERACIONES","nombre_municipio":"A"}]'::jsonb THEN
        RAISE EXCEPTION 'RP-1: catálogo fuera de competencia';
    END IF;
    v_resultado:=fn_reporte_conservacion(NULL,NULL);
    IF (v_resultado->>'disponibles')::integer <> 2 OR (v_resultado->>'incidencias_activas')::integer <> 1
       OR (v_resultado->>'incidencias_criticas')::integer <> 1 THEN
        RAISE EXCEPTION 'RP-1: datos agregados incorrectos: %',v_resultado;
    END IF;
    IF (fn_reporte_conservacion('TEST OPERACIONES','B')->>'disponibles')::integer <> 0 THEN
        RAISE EXCEPTION 'RP-1: expuso territorio ajeno';
    END IF;
END $$;

/**
 * @brief Adoptar rol_funcionario para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_funcionario;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'official_id', true);
CALL sp_cerrar_incidencia(current_setting('test.reporte')::integer);

/**
 * @brief Comprobar cierre y rechazo de cierre repetido.
 *
 * @details Tras el cierre como funcionario, se consulta el estado
 * resuelta y se intenta repetir la operación.
 *
 * @expected check_violation en el segundo cierre.
 */
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=current_setting('test.reporte')::integer AND estado_operativo='resuelta') THEN
        RAISE EXCEPTION 'No cerró incidencia';
    END IF;

    /**
     * @brief Caso negativo: Permitió cerrar dos veces.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_cerrar_incidencia(current_setting('test.reporte')::integer);
        RAISE EXCEPTION 'Permitió cerrar dos veces';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
END $$;

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;
RESET SESSION AUTHORIZATION;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: operaciones de visitante, funcionario e institución'