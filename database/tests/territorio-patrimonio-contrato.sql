-- ============================================================
/**
 * @file database/tests/territorio-patrimonio-contrato.sql
 *
 * @brief Comprueba el contrato estructural de territorio, patrimonio y
 * sus relaciones vinculadas.
 *
 * @spec SDD-TP-07, SDD-TP-06, SDD-TP-04, SDD-TP-05
 *
 * @test Comprueba el contrato estructural de territorio, patrimonio y
 * sus relaciones vinculadas.
 *
 * @scenario Inspecciona el catálogo para contrastar 30 relaciones, sus
 * claves primarias, conjuntos de atributos y nulabilidad; comprueba 37
 * referencias, sus columnas ordenadas y acciones, y dos claves
 * alternas.
 *
 * @expected Cada relación y FK coincide con el modelo enumerado;
 * cuenta_ente_publico.id_cuenta y ente_publico.denominacion tienen
 * restricciones UNIQUE.
 *
 * @restriction RR-1, RR-12, RR-4
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres.
 *
 * @details Los casos negativos emplean subbloques EXCEPTION para
 * revertir los cambios del intento rechazado. Los manejadores verifican
 * el tipo de error y, cuando se indica, el mensaje o la restricción
 * específica. Las condiciones IF y las aserciones del script definen
 * las comprobaciones efectivas.
 *
 * @security El ensayo estructural se ejecuta bajo rv_owner y no
 * pretende comprobar la autorización de las rutinas de aplicación.
 *
 * @transaction Las transacciones se revierten. SET CONSTRAINTS ALL
 * IMMEDIATE adelanta la comprobación de las restricciones diferidas
 * pendientes en los puntos expresos; ROLLBACK no sustituye esa
 * comprobación.
 *
 * @note No comprueba tipos de datos, todas las reglas CHECK ni la
 * ejecución de las cascadas con filas reales. Las cuatro referencias
 * hacia actores ya están incluidas en la lista.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/territorio-catalogo/spec.md
 *
 * @see database/03_reglas/territorio-catalogo.sql
 *
 * @see specs/territory-heritage/patrimonio-hitos/spec.md
 *
 * @see database/03_reglas/patrimonio-hitos.sql
 *
 * @see specs/territory-heritage/patrimonio-anclajes-3d/spec.md
 *
 * @see database/03_reglas/patrimonio-anclajes-3d.sql
 *
 * @see specs/territory-heritage/patrimonio-eventos/spec.md
 *
 * @see database/03_reglas/patrimonio-eventos.sql
 *
 * @see specs/territory-heritage/instituciones-entes/spec.md
 *
 * @see database/03_reglas/instituciones-entes.sql
 *
 * @see specs/territory-heritage/incidencias-gestion/spec.md
 *
 * @see database/03_reglas/incidencias-gestion.sql
 *
 * @see specs/territory-heritage/evaluaciones-publicacion/spec.md
 *
 * @see database/03_reglas/evaluaciones-publicacion.sql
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
DO $$
DECLARE
    v_modelo RECORD;
    v_fk RECORD;
    v_pk TEXT[];
    v_cols TEXT[];
    v_nulos TEXT[];
    v_esperados TEXT[];
BEGIN

    /**
     * @brief Contrastar las relaciones y los atributos del modelo.
     *
     * @details WITH ORDINALITY conserva el orden de conkey;
     * pg_attribute resuelve los números de atributo.
     * information_schema.columns permite comparar el conjunto de
     * nombres y la nulabilidad.
     *
     * @expected Claves primarias en el orden enumerado; solo
     * altura_dentro_estructura de hito y fecha_cierre de incidencia
     * admiten NULL.
     */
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

    /**
     * @brief Contrastar las 37 referencias del modelo.
     *
     * @details Se exige contype f, convalidated, origen y destino
     * correctos y columnas en orden. confupdtype c corresponde a
     * CASCADE; confdeltype r a RESTRICT y c a CASCADE.
     *
     * @expected Todas las FK enumeradas existen, incluidas las cuatro
     * referencias hacia cuenta y funcionario.
     */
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

    /**
     * @brief Verificar la clave alterna de RR-4.
     *
     * @expected UNIQUE (id_cuenta) en cuenta_ente_publico.
     */
    IF NOT EXISTS (SELECT 1 FROM pg_constraint
        WHERE conrelid = 'cuenta_ente_publico'::regclass AND contype = 'u'
          AND pg_get_constraintdef(oid) = 'UNIQUE (id_cuenta)') THEN
        RAISE EXCEPTION 'RR-4: falta unicidad de id_cuenta';
    END IF;

    /**
     * @brief Verificar la clave alterna de RR-12.
     *
     * @expected UNIQUE (denominacion) en ente_publico.
     */
    IF NOT EXISTS (SELECT 1 FROM pg_constraint
        WHERE conrelid = 'ente_publico'::regclass AND contype = 'u'
          AND pg_get_constraintdef(oid) = 'UNIQUE (denominacion)') THEN
        RAISE EXCEPTION 'RR-12: falta unicidad de denominacion';
    END IF;
END;
$$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: contrato estructural de 30 relaciones y 37 FK'