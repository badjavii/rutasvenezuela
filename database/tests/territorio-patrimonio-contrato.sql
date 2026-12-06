-- ============================================================
/**
 * @file database/tests/territorio-patrimonio-contrato.sql
 * @brief Contrato de las relaciones de territorio y patrimonio.
 * @spec SDD-TP-07, SDD-TP-06, SDD-TP-04, SDD-TP-05
 * @test Contrato de las relaciones de territorio y patrimonio.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las estructuras, claves y restricciones exigidas por las comprobaciones
 * coinciden con el modelo.
 * @restriction RR-1, RR-12, RR-4
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Contrato estructural independiente del DDL: capítulo 6.1 y RR-1 a RR-12.
-- Las cuatro referencias a actores se comprueban en una iteración de integración.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
DECLARE
    v_modelo RECORD;
    v_fk RECORD;
    v_pk TEXT[];
    v_cols TEXT[];
    v_nulos TEXT[];
    v_esperados TEXT[];
BEGIN
    FOR v_modelo IN SELECT * FROM (VALUES
        ('estado', 'nombre_estado', ''),
        ('municipio', 'nombre_estado nombre_municipio', ''),
        ('parroquia', 'nombre_estado nombre_municipio nombre_parroquia', ''),
        ('hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'descripcion libre_acceso estado_operativo altura_dentro_estructura'),
        ('categoria', 'denominacion', ''),
        ('clasifica', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito denominacion', ''),
        ('ubicacion_geografica', 'latitud longitud elevacion', ''),
        ('registra', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'latitud longitud elevacion'),
        ('horario', 'dia_semana hora_apertura hora_cierre', ''),
        ('abre', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito dia_semana hora_apertura hora_cierre', ''),
        ('se_ubica_en', 'estado_hito municipio_hito parroquia_hito nombre_hito', 'estado_tramo municipio_tramo nombre_via numero_tramo'),
        ('punto_geoespacial', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito latitud longitud altitud_respecto_suelo', 'azimut inclinacion rotacion radio_activacion escala_visualizacion'),
        ('punto_hipervinculo', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito latitud longitud altitud_respecto_suelo hipervinculo', ''),
        ('recurso_3d', 'id_recurso', 'formato version tamano_mb ruta_almacenamiento descripcion'),
        ('proyecta', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito latitud longitud altitud_respecto_suelo', 'id_recurso'),
        ('evento', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito nombre_evento fecha_inicio', ''),
        ('ente_publico', 'rif_institucional', 'denominacion nivel_territorial funcionario_enlace decreto_adscripcion'),
        ('cuenta_ente_publico', 'rif_institucional', 'id_cuenta'),
        ('competencia', 'rif_institucional nombre_estado nombre_municipio', ''),
        ('incidencia', 'numero_reporte', 'fecha_hora_deteccion nivel_severidad narrativa_evento estado_operativo fecha_estimada_resolucion fecha_cierre'),
        ('genera', 'numero_reporte', 'id_cuenta'),
        ('afecta_hito', 'numero_reporte', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito'),
        ('afecta_tramo', 'numero_reporte nombre_estado nombre_municipio nombre_via numero_tramo', ''),
        ('verifica', 'numero_reporte', 'cedula_funcionario'),
        ('prorroga', 'numero_reporte nueva_fecha', 'justificacion'),
        ('cierra', 'numero_reporte', 'cedula_funcionario'),
        ('evaluacion_experiencia', 'codigo_resena', 'calificacion indice_seguridad opinion_textual fecha_emision recorrido_verificado'),
        ('respaldada_por', 'codigo_resena', 'id_recorrido'),
        ('evalua_hito', 'codigo_resena', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito'),
        ('evalua_ruta', 'codigo_resena', 'nombre_estado nombre_municipio nombre_ruta')
    ) AS m(tabla, pk, atributos) LOOP
        SELECT array_agg(a.attname::text ORDER BY k.ord) INTO v_pk
        FROM pg_constraint c
        CROSS JOIN LATERAL unnest(c.conkey) WITH ORDINALITY AS k(num, ord)
        JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = k.num
        WHERE c.conrelid = to_regclass('rutasvzla.' || v_modelo.tabla) AND c.contype = 'p';
        IF v_pk IS DISTINCT FROM string_to_array(v_modelo.pk, ' ') THEN
            RAISE EXCEPTION 'PK incorrecta: %', v_modelo.tabla;
        END IF;
        SELECT array_agg(column_name::text ORDER BY column_name::text),
               coalesce(array_agg(column_name::text ORDER BY column_name::text)
                        FILTER (WHERE is_nullable = 'YES'), ARRAY[]::text[])
        INTO v_cols, v_nulos
        FROM information_schema.columns
        WHERE table_schema = 'rutasvzla' AND table_name = v_modelo.tabla;
        SELECT array_agg(x ORDER BY x) INTO v_esperados
        FROM unnest(string_to_array(trim(v_modelo.pk || ' ' || v_modelo.atributos), ' ')) AS u(x);
        IF v_cols IS DISTINCT FROM v_esperados THEN
            RAISE EXCEPTION 'Atributos incorrectos: %', v_modelo.tabla;
        END IF;
        IF v_nulos IS DISTINCT FROM (CASE v_modelo.tabla
            WHEN 'hito' THEN ARRAY['altura_dentro_estructura']::text[]
            WHEN 'incidencia' THEN ARRAY['fecha_cierre']::text[]
            ELSE ARRAY[]::text[] END) THEN
            RAISE EXCEPTION 'Nulabilidad incorrecta: %', v_modelo.tabla;
        END IF;
    END LOOP;

    FOR v_fk IN SELECT * FROM (VALUES
        ('municipio', 'nombre_estado', 'estado', 'nombre_estado', 'r'),
        ('parroquia', 'nombre_estado nombre_municipio', 'municipio', 'nombre_estado nombre_municipio', 'r'),
        ('hito', 'nombre_estado nombre_municipio nombre_parroquia', 'parroquia', 'nombre_estado nombre_municipio nombre_parroquia', 'r'),
        ('clasifica', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'r'),
        ('clasifica', 'denominacion', 'categoria', 'denominacion', 'r'),
        ('registra', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'r'),
        ('registra', 'latitud longitud elevacion', 'ubicacion_geografica', 'latitud longitud elevacion', 'r'),
        ('abre', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'r'),
        ('abre', 'dia_semana hora_apertura hora_cierre', 'horario', 'dia_semana hora_apertura hora_cierre', 'r'),
        ('se_ubica_en', 'estado_hito municipio_hito parroquia_hito nombre_hito', 'hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'r'),
        ('se_ubica_en', 'estado_tramo municipio_tramo nombre_via numero_tramo', 'tramo', 'nombre_estado nombre_municipio nombre_via numero_tramo', 'r'),
        ('punto_geoespacial', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'r'),
        ('punto_hipervinculo', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito latitud longitud altitud_respecto_suelo', 'punto_geoespacial', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito latitud longitud altitud_respecto_suelo', 'c'),
        ('proyecta', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito latitud longitud altitud_respecto_suelo', 'punto_geoespacial', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito latitud longitud altitud_respecto_suelo', 'r'),
        ('proyecta', 'id_recurso', 'recurso_3d', 'id_recurso', 'r'),
        ('evento', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'r'),
        ('cuenta_ente_publico', 'rif_institucional', 'ente_publico', 'rif_institucional', 'r'),
        ('cuenta_ente_publico', 'id_cuenta', 'cuenta', 'id_cuenta', 'r'),
        ('genera', 'id_cuenta', 'cuenta', 'id_cuenta', 'r'),
        ('verifica', 'cedula_funcionario', 'funcionario', 'cedula_funcionario', 'r'),
        ('cierra', 'cedula_funcionario', 'funcionario', 'cedula_funcionario', 'r'),
        ('competencia', 'rif_institucional', 'ente_publico', 'rif_institucional', 'r'),
        ('competencia', 'nombre_estado nombre_municipio', 'municipio', 'nombre_estado nombre_municipio', 'r'),
        ('genera', 'numero_reporte', 'incidencia', 'numero_reporte', 'r'),
        ('afecta_hito', 'numero_reporte', 'incidencia', 'numero_reporte', 'r'),
        ('afecta_tramo', 'numero_reporte', 'incidencia', 'numero_reporte', 'r'),
        ('verifica', 'numero_reporte', 'incidencia', 'numero_reporte', 'r'),
        ('prorroga', 'numero_reporte', 'incidencia', 'numero_reporte', 'r'),
        ('cierra', 'numero_reporte', 'incidencia', 'numero_reporte', 'r'),
        ('afecta_hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'r'),
        ('afecta_tramo', 'nombre_estado nombre_municipio nombre_via numero_tramo', 'tramo', 'nombre_estado nombre_municipio nombre_via numero_tramo', 'r'),
        ('respaldada_por', 'codigo_resena', 'evaluacion_experiencia', 'codigo_resena', 'r'),
        ('evalua_hito', 'codigo_resena', 'evaluacion_experiencia', 'codigo_resena', 'r'),
        ('evalua_ruta', 'codigo_resena', 'evaluacion_experiencia', 'codigo_resena', 'r'),
        ('respaldada_por', 'id_recorrido', 'recorrido', 'id_recorrido', 'r'),
        ('evalua_hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'hito', 'nombre_estado nombre_municipio nombre_parroquia nombre_hito', 'r'),
        ('evalua_ruta', 'nombre_estado nombre_municipio nombre_ruta', 'ruta_turistica', 'nombre_estado nombre_municipio nombre_ruta', 'r')
    ) AS f(origen, columnas, destino, referidas, borrado) LOOP
        IF NOT EXISTS (
            SELECT 1 FROM pg_constraint c
            WHERE c.contype = 'f' AND c.convalidated
              AND c.conrelid = to_regclass('rutasvzla.' || v_fk.origen)
              AND c.confrelid = to_regclass('rutasvzla.' || v_fk.destino)
              AND c.confupdtype = 'c' AND c.confdeltype::text = v_fk.borrado
              AND ARRAY(SELECT a.attname::text FROM unnest(c.conkey) WITH ORDINALITY k(n,o)
                        JOIN pg_attribute a ON a.attrelid=c.conrelid AND a.attnum=k.n ORDER BY k.o)
                  = string_to_array(v_fk.columnas, ' ')
              AND ARRAY(SELECT a.attname::text FROM unnest(c.confkey) WITH ORDINALITY k(n,o)
                        JOIN pg_attribute a ON a.attrelid=c.confrelid AND a.attnum=k.n ORDER BY k.o)
                  = string_to_array(v_fk.referidas, ' ')
        ) THEN
            RAISE EXCEPTION 'FK incorrecta o ausente: % -> %', v_fk.origen, v_fk.destino;
        END IF;
    END LOOP;

    -- Claves alternas RR-4 y RR-12.
    IF NOT EXISTS (SELECT 1 FROM pg_constraint
        WHERE conrelid = 'cuenta_ente_publico'::regclass AND contype = 'u'
          AND pg_get_constraintdef(oid) = 'UNIQUE (id_cuenta)') THEN
        RAISE EXCEPTION 'RR-4: falta unicidad de id_cuenta';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint
        WHERE conrelid = 'ente_publico'::regclass AND contype = 'u'
          AND pg_get_constraintdef(oid) = 'UNIQUE (denominacion)') THEN
        RAISE EXCEPTION 'RR-12: falta unicidad de denominacion';
    END IF;
END;
$$;
ROLLBACK;
\echo 'OK: contrato estructural de 30 relaciones y 37 FK'
