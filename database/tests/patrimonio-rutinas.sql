-- ============================================================
/**
 * @file database/tests/patrimonio-rutinas.sql
 * @author Javier Otero
 * @brief Rutinas de gestión patrimonial.
 * @spec SDD-TP-06, SDD-TP-04
 * @test Rutinas de gestión patrimonial.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las operaciones de administración y consulta satisfacen las aserciones.
 * @restriction RR-13
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- ==========================================
-- Pruebas: HU-10/11/13/14, administración patrimonial
-- Responsable: Javier Otero
-- ==========================================
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('TEST-HERITAGE-ADMIN','heritage@example.org');
INSERT INTO cuenta_administrador VALUES ('TEST-HERITAGE-ADMIN',:admin_id);
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS visit_id \gset
INSERT INTO visitante VALUES ('TEST-HERITAGE-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
INSERT INTO cuenta_visitante VALUES ('TEST-HERITAGE-V',:visit_id);
INSERT INTO estado VALUES ('TEST Heritage API');
INSERT INTO municipio VALUES ('TEST Heritage API','M');
INSERT INTO parroquia VALUES ('TEST Heritage API','M','P');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;
-- Preparar el contexto de permisos de prueba: app_rv.
-- Preparar el contexto de permisos de prueba: rol_administrador.
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true);

-- ------------------------------------------
-- HU-11: alta, modificación, consulta y duplicados de categoría.
DO $$
BEGIN
    CALL sp_registrar_categoria('TEST heritage A');
    CALL sp_registrar_categoria('TEST heritage B');
    CALL sp_modificar_categoria('TEST heritage B','TEST heritage C');
    IF NOT EXISTS (SELECT FROM fn_consultar_categorias() WHERE denominacion='TEST heritage C') THEN
        RAISE EXCEPTION 'No se modificó la categoría';
    END IF;
    BEGIN
        CALL sp_registrar_categoria('TEST heritage A');
        RAISE EXCEPTION 'Aceptó categoría duplicada';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
END $$;

-- ------------------------------------------
-- HU-10: asociaciones atómicas, ubicación compartida y horarios.
DO $$
DECLARE
    v_horarios JSONB := '[{"dia_semana":"lunes","hora_apertura":"09:00","hora_cierre":"12:00"}]';
    v_ficha JSONB;
BEGIN
    CALL sp_registrar_hito('TEST Heritage API','M','P','H1','Hito uno',true,'disponible',NULL,10,-66,100,
        ARRAY['TEST heritage A','TEST heritage C']::varchar[],'[]',NULL);
    CALL sp_registrar_hito('TEST Heritage API','M','P','H2','Hito dos',false,'disponible',NULL,10,-66,100,
        ARRAY['TEST heritage A']::varchar[],v_horarios,NULL);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    v_ficha := fn_consultar_hito('TEST Heritage API','M','P','H2');
    IF jsonb_array_length(v_ficha->'horarios') <> 1 OR (v_ficha->'ubicacion'->>'latitud')::numeric <> 10 THEN
        RAISE EXCEPTION 'Ficha incompleta';
    END IF;
    IF (SELECT count(*) FROM fn_consultar_hitos() WHERE nombre_estado='TEST Heritage API') <> 2 THEN
        RAISE EXCEPTION 'Listado incompleto';
    END IF;
    BEGIN
        CALL sp_eliminar_categoria('TEST heritage A');
        RAISE EXCEPTION 'Eliminó categoría única de un hito';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-13:%' THEN RAISE; END IF;
    END;
    CALL sp_eliminar_categoria('TEST heritage C');
    CALL sp_modificar_hito('TEST Heritage API','M','P','H2','TEST Heritage API','M','P','H3',
        'Modificado',true,'en restauración',NULL,10,-66,100,ARRAY['TEST heritage A']::varchar[],'[]',NULL);
    v_ficha := fn_consultar_hito('TEST Heritage API','M','P','H3');
    IF jsonb_array_length(v_ficha->'horarios') <> 0 OR v_ficha->>'estado_operativo' <> 'en restauración' THEN
        RAISE EXCEPTION 'Modificación incompleta';
    END IF;
    BEGIN
        CALL sp_registrar_hito('TEST Heritage API','M','P','H4','Sin categoría',true,'disponible',NULL,10,-66,100,
            ARRAY[]::varchar[],'[]',NULL);
        RAISE EXCEPTION 'Aceptó hito sin categoría';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-13:%' THEN RAISE; END IF;
    END;
    CALL sp_registrar_evento('TEST Heritage API','M','P','H1','Evento','2026-12-08');
    BEGIN
        CALL sp_eliminar_hito('TEST Heritage API','M','P','H1');
        RAISE EXCEPTION 'Eliminó hito con evento';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    CALL sp_eliminar_evento('TEST Heritage API','M','P','H1','Evento','2026-12-08');
END $$;

-- ------------------------------------------
-- HU-13/14: recurso reutilizable, clave compuesta y asociaciones.
DO $$
DECLARE
    v_punto JSONB := '{"latitud":10,"longitud":-66,"altitud_respecto_suelo":2,"azimut":0,"inclinacion":0,"rotacion":0,"radio_activacion":15,"escala_visualizacion":1}';
    v_nuevo JSONB := v_punto || '{"altitud_respecto_suelo":3}';
    v_resultado JSONB;
BEGIN
    CALL sp_registrar_recurso_3d(910001,'glb','1',1,'demo/model.glb','Modelo ficticio');
    CALL sp_registrar_recurso_3d(910002,'glb','1',2,'demo/other.glb','Otro modelo');
    CALL sp_registrar_anclaje('TEST Heritage API','M','P','H1',v_punto,910001,ARRAY['https://example.org/demo']::text[]);
    v_resultado := fn_consultar_anclajes('TEST Heritage API','M','P','H1');
    IF jsonb_array_length(v_resultado) <> 1 OR (v_resultado->0->>'id_recurso')::integer <> 910001
        OR jsonb_array_length(v_resultado->0->'hipervinculos') <> 1 THEN
        RAISE EXCEPTION 'Anclaje incompleto';
    END IF;
    BEGIN
        CALL sp_eliminar_recurso_3d(910001);
        RAISE EXCEPTION 'Eliminó recurso en uso';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    BEGIN
        CALL sp_eliminar_hito('TEST Heritage API','M','P','H1');
        RAISE EXCEPTION 'Eliminó hito con anclaje';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    CALL sp_modificar_anclaje('TEST Heritage API','M','P','H1',10,-66,2,v_nuevo,910002,ARRAY[]::text[]);
    CALL sp_modificar_recurso_3d(910002,910003,'glb','2',2,'demo/v2.glb','Actualizado');
    v_resultado := fn_consultar_anclajes('TEST Heritage API','M','P','H1');
    IF (v_resultado->0->>'altitud_respecto_suelo')::numeric <> 3
       OR (v_resultado->0->>'id_recurso')::integer <> 910003 THEN
        RAISE EXCEPTION 'No se actualizó el anclaje';
    END IF;
    IF jsonb_array_length(fn_consultar_usos_recurso_3d(910003)) <> 1 THEN
        RAISE EXCEPTION 'No informa uso del recurso';
    END IF;
    CALL sp_eliminar_anclaje('TEST Heritage API','M','P','H1',10,-66,3);
    IF NOT EXISTS (SELECT FROM fn_consultar_recursos_3d() WHERE id_recurso=910003) THEN
        RAISE EXCEPTION 'Eliminó recurso junto con anclaje';
    END IF;
    CALL sp_eliminar_recurso_3d(910001);
    CALL sp_eliminar_recurso_3d(910003);
    CALL sp_eliminar_hito('TEST Heritage API','M','P','H1');
    CALL sp_eliminar_hito('TEST Heritage API','M','P','H3');
    CALL sp_eliminar_categoria('TEST heritage A');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
END $$;

-- ------------------------------------------
-- Autorización: rol correcto con cuenta equivocada y rol visitante.
SELECT set_config('app.id_cuenta', :'visit_id', true);
DO $$
BEGIN
    BEGIN
        PERFORM fn_consultar_hitos();
        RAISE EXCEPTION 'Aceptó identidad administrativa falsa';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
-- Preparar el contexto de permisos de prueba: rol_visitante.
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
DO $$
BEGIN
    BEGIN
        CALL sp_registrar_categoria('TEST no permitido');
        RAISE EXCEPTION 'Concedió escritura al visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM fn_consultar_recursos_3d();
        RAISE EXCEPTION 'Concedió consulta administrativa';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM 1 FROM hito;
        RAISE EXCEPTION 'Concedió acceso directo';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;
ROLLBACK;
\echo 'OK: rutinas administrativas de patrimonio'
