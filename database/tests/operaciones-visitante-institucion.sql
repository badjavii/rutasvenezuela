-- ============================================================
/**
 * @file database/tests/operaciones-visitante-institucion.sql
 * @author Javier Otero
 * @brief Operaciones del visitante y los actores institucionales.
 * @spec SDD-TP-01, SDD-TP-02, SDD-TP-08
 * @test Operaciones del visitante y los actores institucionales.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las consultas y operaciones respetan las comprobaciones de identidad y negocio
 * del script.
 * @fixture fixtures/hitos-prueba.sql
 * @restriction RR-100
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- ==========================================
-- HU-01, HU-22, incidencias, RP-1 y VA-4.
-- Responsable: Javier Otero. Datos ficticios, rollback.
-- ==========================================
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
INSERT INTO estado VALUES ('TEST OPERACIONES');
INSERT INTO municipio VALUES ('TEST OPERACIONES','A'),('TEST OPERACIONES','B');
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
INSERT INTO ruta_turistica VALUES ('TEST OPERACIONES','A','R1',60,'08:00','baja'),('TEST OPERACIONES','A','R2',NULL,NULL,NULL);
INSERT INTO ruta_fija VALUES ('TEST OPERACIONES','A','R1');
INSERT INTO ruta_dinamica VALUES ('TEST OPERACIONES','A','R2','privada','a pie');
INSERT INTO crea VALUES ('TEST OPERACIONES','A','R2','TEST-OP-OTHER');
INSERT INTO conforma SELECT 'TEST OPERACIONES','A',r,'TEST OPERACIONES','A','P',h,o
    FROM unnest(ARRAY['R1','R2']) AS r,(VALUES ('H1',1),('H2',2)) AS x(h,o);
INSERT INTO recorrido(fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido AS trip_id \gset
INSERT INTO realiza VALUES (:trip_id,'TEST-OP-V');
INSERT INTO sobre VALUES (:trip_id,'TEST OPERACIONES','A','R1');
INSERT INTO transita VALUES (:trip_id,'TEST OPERACIONES','A','P','H1','2026-11-28 08:15'),(:trip_id,'TEST OPERACIONES','A','P','H2','2026-11-28 08:30');
UPDATE recorrido SET fecha_hora_fin='2026-11-28 09:00',estado_recorrido='completado' WHERE id_recorrido=:trip_id;
-- Preparar recorridos abandonado, activo y ajeno para la consulta de HU-22.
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
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
SELECT set_config('test.abandoned', :'abandoned_id', true);
SELECT set_config('test.active', :'active_id', true);
SELECT set_config('test.foreign', :'foreign_id', true);
SELECT set_config('test.trip', :'trip_id', true);
RESET ROLE;
-- Preparar el contexto de permisos de prueba: app_rv.
SET SESSION AUTHORIZATION app_rv;
-- Preparar el contexto de permisos de prueba: rol_visitante.
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visitor_id', true);

-- ------------------------------------------
-- HU-01: visibilidad de rutas; HU-22: solo recorridos propios.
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
    BEGIN
        PERFORM fn_seguridad_ruta('TEST OPERACIONES','A','R2');
        RAISE EXCEPTION 'Expuso ruta privada ajena';
    EXCEPTION WHEN no_data_found OR insufficient_privilege THEN NULL;
    END;
END $$;
SELECT set_config('app.id_cuenta', :'other_id', true);
DO $$
DECLARE v_codigo VARCHAR;
BEGIN
    BEGIN
        CALL sp_publicar_evaluacion_hito(current_setting('test.trip')::integer,'TEST OPERACIONES','A','P','H2',5,5,'Ajena',v_codigo);
        RAISE EXCEPTION 'Publicó evaluación de recorrido ajeno';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
SELECT set_config('app.id_cuenta', :'visitor_id', true);

-- ------------------------------------------------------------
-- HU-22: catálogo de objetivos propios, con estado y duplicados.
-- ------------------------------------------------------------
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
    BEGIN
        CALL sp_publicar_evaluacion_ruta(current_setting('test.abandoned')::integer,'TEST OPERACIONES','A','R1',5,5,'No válida',v_codigo);
        RAISE EXCEPTION 'HU-22: aceptó ruta abandonada';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_publicar_evaluacion_hito(current_setting('test.trip')::integer,'TEST OPERACIONES','A','P','H2',6,4,'Fuera de rango',v_codigo);
        RAISE EXCEPTION 'HU-22: aceptó calificación inválida';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
END $$;
SELECT set_config('app.id_cuenta', '', true);
DO $$
BEGIN
    BEGIN
        PERFORM fn_consultar_objetivos_evaluacion();
        RAISE EXCEPTION 'HU-22: catálogo sin identidad';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
SELECT set_config('app.id_cuenta', :'visitor_id', true);

-- HU-19: opciones de catálogo sin permisos directos de lectura.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(fn_consultar_objetivos_incidencia()->'hitos') x
        WHERE x->>'nombre_estado'='TEST OPERACIONES' AND x->>'nombre_hito'='H1') THEN
        RAISE EXCEPTION 'HU-19: objetivo de reporte ausente';
    END IF;
    BEGIN
        PERFORM fn_detalle_incidencias_gestion();
        RAISE EXCEPTION 'HU-20: visitante pudo consultar gestión';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;

-- ------------------------------------------
-- Reportar: número generado y estado preliminar.
CALL sp_reportar_incidencia((statement_timestamp() AT TIME ZONE 'America/Caracas')::timestamp,
    ((statement_timestamp() AT TIME ZONE 'America/Caracas')::date+3),
    'crítico','Prueba crítica','{"nombre_estado":"TEST OPERACIONES","nombre_municipio":"A","nombre_parroquia":"P","nombre_hito":"H1"}','[]',NULL) \gset
SELECT set_config('test.reporte', :'p_reporte', true);
DO $$
BEGIN
    IF fn_seguridad_ruta('TEST OPERACIONES','A','R1')->>'nivel' <> 'verde' THEN
        RAISE EXCEPTION 'VA-4: preliminar no afecta semáforo';
    END IF;
END $$;
-- Preparar el contexto de permisos de prueba: rol_funcionario.
SET LOCAL ROLE rol_funcionario;
SELECT set_config('app.id_cuenta', :'official_id', true);

-- ------------------------------------------
-- Verificación y prórroga, solo funcionario competente.
DO $$
DECLARE v_id INTEGER:=current_setting('test.reporte')::integer;
BEGIN
    IF NOT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=v_id AND estado_operativo='preliminar') THEN
        RAISE EXCEPTION 'Falta preliminar competente';
    END IF;
    CALL sp_verificar_incidencia(v_id,true,'crítico');
    BEGIN
        CALL sp_prorrogar_incidencia(v_id,((statement_timestamp() AT TIME ZONE 'America/Caracas')::date+2),'Fecha inferior');
        RAISE EXCEPTION 'Aceptó prórroga no posterior';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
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
-- Preparar el contexto de permisos de prueba: rol_visitante.
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visitor_id', true);
DO $$
BEGIN
    IF fn_seguridad_ruta('TEST OPERACIONES','A','R1')->>'nivel' <> 'rojo' THEN
        RAISE EXCEPTION 'VA-4: no detectó incidencia crítica activa';
    END IF;
END $$;
-- Preparar el contexto de permisos de prueba: rol_ente.
SET LOCAL ROLE rol_ente;
SELECT set_config('app.id_cuenta', :'entity_id', true);

-- ------------------------------------------
-- RP-1: competencia territorial y conteo de incidencias distintas.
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
-- Preparar el contexto de permisos de prueba: rol_funcionario.
SET LOCAL ROLE rol_funcionario;
SELECT set_config('app.id_cuenta', :'official_id', true);
CALL sp_cerrar_incidencia(current_setting('test.reporte')::integer);
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=current_setting('test.reporte')::integer AND estado_operativo='resuelta') THEN
        RAISE EXCEPTION 'No cerró incidencia';
    END IF;
    BEGIN
        CALL sp_cerrar_incidencia(current_setting('test.reporte')::integer);
        RAISE EXCEPTION 'Permitió cerrar dos veces';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
RESET SESSION AUTHORIZATION;
ROLLBACK;
\echo 'OK: operaciones de visitante, funcionario e institución'
