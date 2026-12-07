-- ============================================================
/**
 * @file database/05_datos/actores-v18.sql
 *
 * @author Valeria Loreto
 *
 * @brief Puebla el catálogo administrativo de actores para V18.
 *
 * @spec SDD-AC-01, SDD-AC-02
 *
 * @dataset 8 visitantes, 10 funcionarios y 8 comercios, con cuentas
 * individuales y relaciones obligatorias.
 *
 * @source Identificadores, nombres, datos personales y comerciales
 * simulados; coordenadas de referencia para la demostración, no un
 * padrón real.
 *
 * @dependencies instituciones-entes.sql (DEMO-J-001 a DEMO-J-005);
 * tablas de identidad, comercio, horario y ubicación.
 *
 * @tables visitante, cuenta, cuenta_visitante, funcionario,
 * cuenta_funcionario, pertenece_a, horario, comercio, cuenta_comercio,
 * ubicacion_geografica, ubicado, disponible
 *
 * @pre Ejecutar mediante build.sql, después de las fases 01 a 04 y en
 * el orden de carga definido allí, con los privilegios de construcción.
 *
 * @details Diversifica nombres, procedencias, grupos sanguíneos,
 * necesidades de accesibilidad, instituciones, categorías y aforos para
 * probar búsqueda, ordenamiento y paginación.
 *
 * @security Los hashes bcrypt se generan a partir de UUID aleatorios
 * con salt y costo 10. demo-acceso.sql habilita las cuentas de
 * demostración que selecciona; no se incluyen claves en texto plano.
 *
 * @transaction La carga participa en la transacción de build.sql. Las
 * restricciones inmediatas se aplican durante las escrituras; las
 * diferidas inicialmente se comprueban al confirmar, salvo SET
 * CONSTRAINTS.
 *
 * @note ON CONFLICT DO NOTHING y FOUND evitan generar cuentas nuevas
 * para actores existentes; no reparan asociaciones incompletas ni
 * actualizan sus datos.
 *
 * @see specs/actors-commerce/actores-identidades/spec.md
 *
 * @see specs/actors-commerce/actores-comercios/spec.md
 *
 * @see database/build.sql
 *
 * @see database/demo-acceso.sql
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la carga de datos.
 *
 * @details Prioriza rutasvzla para resolver los objetos no calificados.
 * Los demás esquemas conservan el orden indicado: rutasvzla,
 * pg_catalog. SET LOCAL limita la configuración a la transacción de
 * construcción.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza. Esta sentencia no modifica el search_path fijado dentro de
 * las rutinas.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;

/**
 * @brief Carga coordinada de actores y cuentas.
 *
 * @details Los registros de VALUES se recorren con FOR; RETURNING
 * obtiene el id_cuenta generado por el gestor para cada asociación.
 *
 * El bloque anónimo se ejecuta una sola vez por invocación del archivo.
 * La asociación entre actor y cuenta utiliza la clave generada y no
 * presupone una numeración fija.
 *
 * @see cuenta
 *
 * @see cuenta_visitante
 *
 * @see cuenta_funcionario
 *
 * @see cuenta_comercio
 */
DO $$
DECLARE
    persona record;
    local_comercial record;
    cuenta_nueva integer;
BEGIN

    /**
     * @brief Visitantes de demostración.
     *
     * @details Los ocho perfiles incluyen distintas nacionalidades,
     * idiomas, grupos sanguíneos y necesidades de accesibilidad. El
     * teléfono se construye con un prefijo ficticio y los dos últimos
     * caracteres del documento.
     *
     * ON CONFLICT sobre cedula_pasaporte evita insertar un perfil
     * duplicado. FOUND se evalúa inmediatamente después del INSERT:
     * solo un perfil nuevo obtiene una cuenta con hash y la asociación
     * correspondiente.
     *
     * @see visitante
     *
     * @see cuenta
     *
     * @see cuenta_visitante
     */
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

    /**
     * @brief Funcionarios de demostración.
     *
     * @details Los diez funcionarios se reparten entre los cinco entes
     * DEMO-J. Si se inserta el perfil, se crea su cuenta y se registra
     * pertenece_a con la institución indicada.
     *
     * Cada ente recibe dos funcionarios del conjunto. La asociación
     * pertenece_a se registra únicamente si el funcionario es nuevo; no
     * se reasigna una adscripción ya existente.
     *
     * @see funcionario
     *
     * @see cuenta_funcionario
     *
     * @see pertenece_a
     */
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

    /**
     * @brief Catálogo compartido de horarios.
     *
     * @details Se registran dos franjas de ocho horas; se reutilizan si
     * la clave ya existe.
     *
     * El catálogo se puebla antes de disponible. Las dos claves de
     * horario se comparten entre los comercios y no se sobrescriben
     * ante conflictos.
     *
     * @see horario
     */
    INSERT INTO horario VALUES ('martes','08:00','16:00'), ('viernes','09:00','17:00') ON CONFLICT DO NOTHING;

    /**
     * @brief Comercios de demostración.
     *
     * @details Los ocho comercios cubren gastronomía, servicios
     * sanitarios y alquiler de equipos. Se generan identificadores de
     * permiso y banco ficticios, se crea la cuenta, se reutiliza la
     * ubicación si existe y se asocia el horario mediante make_time.
     *
     * La condición FOUND también protege la creación de cuenta y de
     * asociaciones del comercio. La ubicación se identifica por
     * latitud, longitud y elevación. make_time construye apertura y
     * cierre a partir de la hora inicial y una duración de ocho horas.
     *
     * @see comercio
     *
     * @see cuenta_comercio
     *
     * @see ubicacion_geografica
     *
     * @see ubicado
     *
     * @see disponible
     */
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