-- ============================================================
/**
 * @file database/tests/recursos-3d-cercanos.sql
 *
 * @author Javier Otero
 *
 * @brief Comprueba la consulta de anclajes tridimensionales cercanos
 * (HU-02).
 *
 * @spec SDD-TP-04
 *
 * @test Comprueba la consulta de anclajes tridimensionales cercanos
 * (HU-02).
 *
 * @scenario Prepara un recurso glTF asociado a cuatro puntos, tres
 * cerca del origen y uno próximo al antimeridiano; dos puntos tienen la
 * misma posición horizontal con radios diferentes.
 *
 * @expected Se obtienen dos resultados ordenados por distancia cerca
 * del origen, con los atributos e hipervínculos comprobados; se
 * verifica el antimeridiano y se rechazan entradas o identidades
 * inválidas.
 *
 * @fixture fixtures/hitos-prueba.sql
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
 * @note La elevación del observador se suministra como parámetro; los
 * resultados de esta prueba muestran que la diferencia vertical no
 * excluye los puntos próximos horizontalmente. No se renderiza el
 * recurso glTF.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/patrimonio-anclajes-3d/spec.md
 *
 * @see database/03_reglas/patrimonio-anclajes-3d.sql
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
INSERT INTO estado VALUES ('TEST HU02');
INSERT INTO municipio VALUES ('TEST HU02','M');

/**
 * @brief Incluir fixtures/hitos-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/hitos-prueba.sql
SELECT pg_temp.crear_hitos('TEST HU02','M','P','H1');
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS visitor_id \gset
INSERT INTO visitante VALUES ('TEST-HU02-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
INSERT INTO cuenta_visitante VALUES ('TEST-HU02-V',:visitor_id);
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('TEST-HU02-A','hu02@example.org');
INSERT INTO cuenta_administrador VALUES ('TEST-HU02-A',:admin_id);
INSERT INTO recurso_3d VALUES (920001,'gltf','2.0',1,'/models/demo.gltf','Modelo de prueba');

/**
 * @brief Construir puntos con radios de activación diferenciados.
 *
 * @details El origen tiene radio 10 m. Dos puntos a unos 10,01 m tienen
 * radios 11 y 9 m respectivamente; el cuarto permite ensayar el cruce
 * del antimeridiano.
 */
INSERT INTO punto_geoespacial VALUES
 ('TEST HU02','M','P','H1',0,0,2,30,-10,45,10,1),
 ('TEST HU02','M','P','H1',0,0.000090,3,0,0,0,11,2),
 ('TEST HU02','M','P','H1',0,0.000090,4,0,0,0,9,1),
 ('TEST HU02','M','P','H1',0,-179.999950,0,0,0,0,20,1);
INSERT INTO proyecta SELECT nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,latitud,longitud,altitud_respecto_suelo,920001 FROM punto_geoespacial WHERE nombre_estado='TEST HU02';
INSERT INTO punto_hipervinculo VALUES
 ('TEST HU02','M','P','H1',0,0,2,'https://example.org/a'),
 ('TEST HU02','M','P','H1',0,0,2,'https://example.org/b');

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
DO $$
DECLARE
    v_result JSONB;
BEGIN

    /**
     * @brief Consultar desde el origen con elevación 850.
     *
     * @expected Dos anclajes, a 0 y aproximadamente 10,01 metros, en
     * ese orden. Se comprueban orientación, escala, metadatos e
     * hipervínculos.
     */
    v_result := fn_recursos_3d_cercanos(0,0,850);
    IF jsonb_array_length(v_result) <> 2
       OR (v_result->0->>'distancia_m')::numeric <> 0
       OR (v_result->1->>'distancia_m')::numeric NOT BETWEEN 10 AND 10.02
       OR (v_result->0->>'altitud_respecto_suelo')::numeric <> 2
       OR (v_result->0->>'azimut')::numeric <> 30
       OR (v_result->0->>'inclinacion')::numeric <> -10
       OR (v_result->0->>'rotacion')::numeric <> 45
       OR (v_result->1->>'escala_visualizacion')::numeric <> 2
       OR v_result->0->'recurso'->>'formato' IS DISTINCT FROM 'gltf'
       OR v_result->0->'recurso'->>'ruta_almacenamiento' IS DISTINCT FROM '/models/demo.gltf'
       OR jsonb_array_length(v_result->0->'hipervinculos') <> 2
       OR v_result->1->'hipervinculos' IS DISTINCT FROM '[]'::jsonb THEN
        RAISE EXCEPTION 'HU-02: resultado inesperado: %',v_result;
    END IF;
    IF fn_recursos_3d_cercanos(30,30,0) IS DISTINCT FROM '[]'::jsonb THEN
        RAISE EXCEPTION 'HU-02: esperaba lista vacía';
    END IF;
    IF jsonb_array_length(fn_recursos_3d_cercanos(0,179.999950,0)) <> 1 THEN
        RAISE EXCEPTION 'HU-02: distancia incorrecta en antimeridiano';
    END IF;
END $$;
DO $$
BEGIN

    /**
     * @brief Caso negativo: Aceptó latitud inválida.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected invalid_parameter_value.
     */
    BEGIN
        PERFORM fn_recursos_3d_cercanos(91,0,0);
        RAISE EXCEPTION 'Aceptó latitud inválida';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    /**
     * @brief Caso negativo: Aceptó elevación nula.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected invalid_parameter_value.
     */
    BEGIN
        PERFORM fn_recursos_3d_cercanos(0,0,NULL);
        RAISE EXCEPTION 'Aceptó elevación nula';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta','',true);
DO $$
BEGIN

    /**
     * @brief Caso negativo: Aceptó identidad ausente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM fn_recursos_3d_cercanos(0,0,0);
        RAISE EXCEPTION 'Aceptó identidad ausente';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv_admin;

/**
 * @brief Adoptar rol_administrador para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_administrador;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'admin_id', true);
DO $$
BEGIN

    /**
     * @brief Caso negativo: Concedió HU-02 al administrador.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM fn_recursos_3d_cercanos(0,0,0);
        RAISE EXCEPTION 'Concedió HU-02 al administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;