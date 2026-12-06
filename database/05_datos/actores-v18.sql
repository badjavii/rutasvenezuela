-- ============================================================
/**
 * @file database/05_datos/actores-v18.sql
 * @author Valeria Loreto
 * @brief Actores ficticios para búsqueda, ordenamiento y paginación de V18.
 * @spec SDD-AC-01, SDD-AC-02
 * @dataset Visitantes, funcionarios y comercios ficticios con sus cuentas y relaciones.
 * @dependencies instituciones-entes, catálogos de horarios y ubicaciones.
 * @tables visitante, cuenta, cuenta_visitante, funcionario, cuenta_funcionario, pertenece_a,
 * horario, comercio, cuenta_comercio, ubicacion_geografica, ubicado, disponible
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 * @security Los hashes se generan con valores aleatorios; las claves DEMO se habilitan
 * mediante demo-acceso.sql.
 */
-- ============================================================

-- Valeria Loreto · Actores ficticios para buscar, ordenar y paginar en V18.
-- Las claves con prefijo de demostración funcionan con database/demo-acceso.sql.
SET LOCAL search_path TO rutasvzla, pg_catalog;

DO $$
DECLARE
    persona record;
    local_comercial record;
    cuenta_nueva integer;
BEGIN
    FOR persona IN SELECT * FROM (VALUES
        ('DEMO-V-V01','Mariana','Palacios','Venezuela','español','A+','Acceso sin escalones'),
        ('DEMO-V-V02','Elena','Lugo','Venezuela','español','O+','Ninguna'),
        ('DEMO-V-V03','Tomás','Núñez','Colombia','español','B+','Ninguna'),
        ('DEMO-V-V04','Beatriz','Silva','Brasil','portugués','AB+','Guía de lectura fácil'),
        ('DEMO-V-V05','Laura','Rivas','Venezuela','español','A-','Ninguna'),
        ('DEMO-V-V06','Andrea','Ferrer','Venezuela','español','O-','Acceso sin escalones'),
        ('DEMO-V-V07','Luis','Paredes','Ecuador','español','B-','Ninguna'),
        ('DEMO-V-V08','Clara','Molina','Venezuela','español','AB-','Ninguna')
    ) AS v(documento,nombre,apellido,pais,idioma,sangre,accesibilidad) LOOP
        INSERT INTO visitante VALUES (persona.documento, persona.nombre, persona.apellido,
            persona.pais, persona.idioma, '000-000-' || right(persona.documento,2), persona.sangre, persona.accesibilidad)
            ON CONFLICT (cedula_pasaporte) DO NOTHING;
        IF FOUND THEN
            INSERT INTO cuenta(contrasena) VALUES (extensions.crypt(gen_random_uuid()::text, extensions.gen_salt('bf',10)))
                RETURNING id_cuenta INTO cuenta_nueva;
            INSERT INTO cuenta_visitante VALUES (persona.documento, cuenta_nueva);
        END IF;
    END LOOP;

    FOR persona IN SELECT * FROM (VALUES
        ('DEMO-V-F01','Sara Valera','Inspectora de patrimonio','DEMO-J-001'),
        ('DEMO-V-F02','José Duarte','Coordinador cultural','DEMO-J-002'),
        ('DEMO-V-F03','Ana Leal','Técnica de conservación','DEMO-J-003'),
        ('DEMO-V-F04','Pablo Salas','Inspector de turismo','DEMO-J-004'),
        ('DEMO-V-F05','María Reyes','Enlace de patrimonio','DEMO-J-005'),
        ('DEMO-V-F06','Rafael Mora','Inspector de patrimonio','DEMO-J-001'),
        ('DEMO-V-F07','Isabel Arce','Promotora cultural','DEMO-J-002'),
        ('DEMO-V-F08','César Díaz','Coordinador de rutas','DEMO-J-003'),
        ('DEMO-V-F09','Luisa Paz','Orientadora turística','DEMO-J-004'),
        ('DEMO-V-F10','Elías Acosta','Técnico de conservación','DEMO-J-005')
    ) AS f(documento,nombre,cargo,institucion) LOOP
        INSERT INTO funcionario VALUES (persona.documento, persona.nombre, persona.cargo)
            ON CONFLICT (cedula_funcionario) DO NOTHING;
        IF FOUND THEN
            INSERT INTO cuenta(contrasena) VALUES (extensions.crypt(gen_random_uuid()::text, extensions.gen_salt('bf',10)))
                RETURNING id_cuenta INTO cuenta_nueva;
            INSERT INTO cuenta_funcionario VALUES (persona.documento, cuenta_nueva);
            INSERT INTO pertenece_a VALUES (persona.documento, persona.institucion);
        END IF;
    END LOOP;

    INSERT INTO horario VALUES ('martes','08:00','16:00'), ('viernes','09:00','17:00') ON CONFLICT DO NOTHING;
    FOR local_comercial IN SELECT * FROM (VALUES
        ('J-DEMO-V-01','Arepera de La Pastora','gastronómico',30,10.5142,-66.9271,990,'martes',8),
        ('J-DEMO-V-02','Café de San Bernardino','gastronómico',24,10.5120,-66.8965,950,'viernes',9),
        ('J-DEMO-V-03','Botica de La Candelaria','sanitario',12,10.5058,-66.9032,920,'martes',8),
        ('J-DEMO-V-04','Bicicletas de Los Palos Grandes','alquiler de equipos',15,10.5010,-66.8390,900,'viernes',9),
        ('J-DEMO-V-05','Cocina de El Hatillo','gastronómico',32,10.4251,-66.8240,1130,'martes',8),
        ('J-DEMO-V-06','Farmacia de Santa Paula','sanitario',14,10.4651,-66.8292,920,'viernes',9),
        ('J-DEMO-V-07','Excursiones de Sebucán','alquiler de equipos',18,10.5020,-66.8194,935,'martes',8),
        ('J-DEMO-V-08','Dulcería de San José','gastronómico',20,10.5164,-66.9095,960,'viernes',9)
    ) AS c(rif,nombre,categoria,aforo,latitud,longitud,elevacion,dia,apertura) LOOP
        INSERT INTO comercio VALUES (local_comercial.rif, local_comercial.nombre, local_comercial.categoria,
            local_comercial.aforo, 'PS-' || local_comercial.rif, 'DEMO-BANCO-' || right(local_comercial.rif,2))
            ON CONFLICT (rif_juridico) DO NOTHING;
        IF FOUND THEN
            INSERT INTO cuenta(contrasena) VALUES (extensions.crypt(gen_random_uuid()::text, extensions.gen_salt('bf',10)))
                RETURNING id_cuenta INTO cuenta_nueva;
            INSERT INTO cuenta_comercio VALUES (local_comercial.rif, cuenta_nueva);
            INSERT INTO ubicacion_geografica VALUES (local_comercial.latitud, local_comercial.longitud, local_comercial.elevacion)
                ON CONFLICT DO NOTHING;
            INSERT INTO ubicado VALUES (local_comercial.rif, local_comercial.latitud, local_comercial.longitud, local_comercial.elevacion);
            INSERT INTO disponible VALUES (local_comercial.rif, local_comercial.dia,
                make_time(local_comercial.apertura,0,0), make_time(local_comercial.apertura+8,0,0));
        END IF;
    END LOOP;
END;
$$;
