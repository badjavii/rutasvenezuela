-- Patrimonio: pruebas estructurales RR-1, 2, 74, 76, 78.
-- Las reglas de participación total, solapamiento y competencia territorial
-- se añaden en una iteración posterior con triggers y pruebas propias.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

DO $$
BEGIN
    INSERT INTO estado VALUES ('Patrimonio A');
    INSERT INTO municipio VALUES ('Patrimonio A', 'Municipio A');
    INSERT INTO parroquia VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A');
    INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Museo de prueba', true, 'disponible', NULL);
    INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Plaza', 'Plaza de prueba', true, 'en restauración', NULL);
    INSERT INTO categoria VALUES ('Museos'), ('Historia');
    INSERT INTO clasifica VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Museos');
    INSERT INTO clasifica VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Historia');
    INSERT INTO ubicacion_geografica VALUES (10.5, -66.9, 900);
    INSERT INTO registra VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 10.5, -66.9, 900);
    INSERT INTO registra VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Plaza', 10.5, -66.9, 900);
    INSERT INTO horario VALUES ('miércoles', '08:00', '12:00'), ('miércoles', '12:00', '16:00');
    UPDATE hito SET libre_acceso = false WHERE nombre_hito = 'Museo' AND nombre_estado = 'Patrimonio A';
    INSERT INTO abre VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'miércoles', '08:00', '12:00');
    INSERT INTO abre VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'miércoles', '12:00', '16:00');

    BEGIN
        INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Duplicado', true, 'disponible', NULL);
        RAISE EXCEPTION 'Se aceptó hito duplicado';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Otro', 'Inválido', true, 'desconocido', NULL);
        RAISE EXCEPTION 'Se aceptó estado operativo fuera de RR-74';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Inexistente', 'Otro', 'Inválido', true, 'disponible', NULL);
        RAISE EXCEPTION 'Se aceptó parroquia inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO ubicacion_geografica VALUES (90.000001, 0, 0);
        RAISE EXCEPTION 'Se aceptó latitud fuera de RR-78';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO ubicacion_geografica VALUES (0, -180.000001, 0);
        RAISE EXCEPTION 'Se aceptó longitud fuera de RR-78';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO ubicacion_geografica VALUES (90, 180, 0), (-90, -180, 0);
    BEGIN
        INSERT INTO registra VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 90, 180, 0);
        RAISE EXCEPTION 'Se aceptó segunda ubicación para el hito';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO horario VALUES ('feriado', '08:00', '12:00');
        RAISE EXCEPTION 'Se aceptó día fuera de RR-76';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO horario VALUES ('lunes', '12:00', '12:00');
        RAISE EXCEPTION 'Se aceptó cierre igual a apertura';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO clasifica VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Inexistente');
        RAISE EXCEPTION 'Se aceptó categoría inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO se_ubica_en VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Patrimonio A', 'Municipio A', 'Inexistente', 1);
        RAISE EXCEPTION 'Se aceptó tramo inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    UPDATE parroquia SET nombre_parroquia = 'Parroquia B' WHERE nombre_estado = 'Patrimonio A';
    IF NOT EXISTS (SELECT 1 FROM registra WHERE nombre_estado = 'Patrimonio A' AND nombre_parroquia = 'Parroquia B' AND nombre_hito = 'Museo') THEN
        RAISE EXCEPTION 'No se propagó el cambio de parroquia';
    END IF;
    BEGIN
        DELETE FROM parroquia WHERE nombre_estado = 'Patrimonio A';
        RAISE EXCEPTION 'Se eliminó parroquia con hitos';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
END
$$;
ROLLBACK;
\echo 'OK: patrimonio-hitos (estructuras)'
