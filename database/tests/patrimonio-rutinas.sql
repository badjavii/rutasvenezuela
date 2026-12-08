-- ============================================================
/**
 * @file database/tests/patrimonio-rutinas.sql
 *
 * @author Javier Otero
 *
 * @brief Verifica las rutinas administrativas de categorías, hitos,
 * eventos y anclajes tridimensionales (HU-10, HU-11, HU-13 y HU-14).
 *
 * @spec SDD-TP-06, SDD-TP-04
 *
 * @test Verifica las rutinas administrativas de categorías, hitos,
 * eventos y anclajes tridimensionales (HU-10, HU-11, HU-13 y HU-14).
 *
 * @scenario Prepara cuentas de administrador y visitante, territorio,
 * dos hitos con acceso diferente y dos recursos 3D. Prueba altas,
 * consultas, cambios de clave y eliminaciones, así como restricciones
 * por dependencias y autorización.
 *
 * @expected Las fichas reflejan las asociaciones y cambios comprobados;
 * se preserva la categoría obligatoria y se impide eliminar hitos o
 * recursos en uso. Los roles y cuentas no autorizados son rechazados.
 *
 * @restriction RR-13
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
 * @note Los recursos GLB y sus hipervínculos son metadatos ficticios;
 * no se carga ni renderiza un archivo tridimensional. Las
 * comprobaciones JSONB se limitan a los atributos consultados.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/patrimonio-hitos/spec.md
 *
 * @see database/03_reglas/patrimonio-hitos.sql
 *
 * @see specs/territory-heritage/patrimonio-eventos/spec.md
 *
 * @see database/03_reglas/patrimonio-eventos.sql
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

/**
 * @brief Preparar identidades y territorio.
 *
 * @details Crea cuentas separadas para administrador y visitante y
 * captura admin_id y visit_id mediante RETURNING y el metacomando de
 * psql. Prepara una parroquia para las operaciones de patrimonio.
 */
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('TEST-HERITAGE-ADMIN','heritage@example.org');
INSERT INTO cuenta_administrador VALUES ('TEST-HERITAGE-ADMIN',:admin_id);
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS visit_id \gset
INSERT INTO visitante VALUES ('TEST-HERITAGE-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
INSERT INTO cuenta_visitante VALUES ('TEST-HERITAGE-V',:visit_id);
INSERT INTO estado VALUES ('TEST Heritage API');
INSERT INTO municipio VALUES ('TEST Heritage API','M');
INSERT INTO parroquia VALUES ('TEST Heritage API','M','P');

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

/**
 * @brief Comprobar las operaciones de categorías (HU-11).
 *
 * @details Registra A y B, modifica B por C y consulta el listado.
 *
 * @expected La categoría C aparece y el alta repetida de A produce
 * unique_violation.
 */
DO $$
BEGIN
    CALL sp_registrar_categoria('TEST heritage A');
    CALL sp_registrar_categoria('TEST heritage B');
    CALL sp_modificar_categoria('TEST heritage B','TEST heritage C');
    IF NOT EXISTS (SELECT FROM fn_consultar_categorias() WHERE denominacion='TEST heritage C') THEN
        RAISE EXCEPTION 'No se modificó la categoría';
    END IF;

    /**
     * @brief Caso negativo: Aceptó categoría duplicada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_registrar_categoria('TEST heritage A');
        RAISE EXCEPTION 'Aceptó categoría duplicada';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
END $$;

/**
 * @brief Comprobar las operaciones de hitos (HU-10).
 *
 * @details H1 tiene dos categorías y libre acceso; H2 tiene una
 * categoría y una franja de lunes. Comparten coordenadas. Se fuerzan
 * las restricciones, se consulta H2 y se comprueba el listado.
 *
 * @expected La ficha contiene un horario y latitud 10; el listado
 * contiene dos hitos de ensayo.
 */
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

    /**
     * @brief Caso negativo: Eliminó categoría única de un hito.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-13:%.
     */
    BEGIN
        CALL sp_eliminar_categoria('TEST heritage A');
        RAISE EXCEPTION 'Eliminó categoría única de un hito';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-13:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Eliminar una categoría prescindible y modificar un hito.
     *
     * @details H1 conserva la categoría A al eliminar C. H2 se renombra
     * H3, pasa a libre acceso y en restauración, con un arreglo vacío
     * de horarios.
     *
     * @expected La ficha de H3 presenta cero horarios y el estado en
     * restauración.
     */
    CALL sp_eliminar_categoria('TEST heritage C');
    CALL sp_modificar_hito('TEST Heritage API','M','P','H2','TEST Heritage API','M','P','H3',
        'Modificado',true,'en restauración',NULL,10,-66,100,ARRAY['TEST heritage A']::varchar[],'[]',NULL);
    v_ficha := fn_consultar_hito('TEST Heritage API','M','P','H3');
    IF jsonb_array_length(v_ficha->'horarios') <> 0 OR v_ficha->>'estado_operativo' <> 'en restauración' THEN
        RAISE EXCEPTION 'Modificación incompleta';
    END IF;

    /**
     * @brief Caso negativo: Aceptó hito sin categoría.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-13:%.
     */
    BEGIN
        CALL sp_registrar_hito('TEST Heritage API','M','P','H4','Sin categoría',true,'disponible',NULL,10,-66,100,
            ARRAY[]::varchar[],'[]',NULL);
        RAISE EXCEPTION 'Aceptó hito sin categoría';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-13:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Preparar una dependencia de evento.
     *
     * @details Registra Evento en H1 e intenta eliminar el hito antes
     * de quitar el evento.
     *
     * @expected La eliminación de H1 es rechazada; el evento puede
     * eliminarse independientemente.
     */
    CALL sp_registrar_evento('TEST Heritage API','M','P','H1','Evento','2026-12-08');

    /**
     * @brief Caso negativo: Eliminó hito con evento.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        CALL sp_eliminar_hito('TEST Heritage API','M','P','H1');
        RAISE EXCEPTION 'Eliminó hito con evento';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    CALL sp_eliminar_evento('TEST Heritage API','M','P','H1','Evento','2026-12-08');
END $$;

/**
 * @brief Comprobar recursos y anclajes tridimensionales (HU-13 y
 * HU-14).
 *
 * @details Registra dos recursos y un anclaje de H1. v_punto define
 * posición, orientación, radio y escala; v_nuevo reemplaza su altitud
 * respecto del suelo con 3 mediante concatenación JSONB.
 *
 * @expected La consulta encuentra un anclaje, recurso 910001 y un
 * hipervínculo.
 */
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

    /**
     * @brief Caso negativo: Eliminó recurso en uso.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        CALL sp_eliminar_recurso_3d(910001);
        RAISE EXCEPTION 'Eliminó recurso en uso';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Eliminó hito con anclaje.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        CALL sp_eliminar_hito('TEST Heritage API','M','P','H1');
        RAISE EXCEPTION 'Eliminó hito con anclaje';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Cambiar la clave del anclaje y el recurso proyectado.
     *
     * @details El anclaje cambia de altitud 2 a 3 y pasa al recurso
     * 910002. Se cambia luego el identificador del recurso a 910003 y
     * se consultan el anclaje y los usos.
     *
     * @expected Altitud 3, recurso 910003 y un uso asociado.
     */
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

    /**
     * @brief Eliminar el anclaje y posteriormente los objetos libres.
     *
     * @details La eliminación del punto no debe eliminar su recurso.
     * Una vez retirada la asociación, se eliminan los recursos, hitos y
     * categoría que ya no tienen dependencias.
     *
     * @expected La consulta sigue encontrando el recurso antes de
     * eliminarlo explícitamente; las restricciones pendientes se
     * satisfacen.
     */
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

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'visit_id', true);

/**
 * @brief Rechazar una identidad administrativa discordante.
 *
 * @details Se conserva rol_administrador pero app.id_cuenta contiene la
 * cuenta visitante.
 *
 * @expected insufficient_privilege.
 */
DO $$
BEGIN

    /**
     * @brief Caso negativo: Aceptó identidad administrativa falsa.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM fn_consultar_hitos();
        RAISE EXCEPTION 'Aceptó identidad administrativa falsa';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;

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
 * @brief Rechazar accesos administrativos desde el visitante.
 *
 * @details Intenta escribir categorías, consultar recursos
 * administrativos y leer directamente hito.
 *
 * @expected Cada operación produce insufficient_privilege.
 */
DO $$
BEGIN

    /**
     * @brief Caso negativo: Concedió escritura al visitante.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        CALL sp_registrar_categoria('TEST no permitido');
        RAISE EXCEPTION 'Concedió escritura al visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Caso negativo: Concedió consulta administrativa.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM fn_consultar_recursos_3d();
        RAISE EXCEPTION 'Concedió consulta administrativa';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Caso negativo: Concedió acceso directo.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM 1 FROM hito;
        RAISE EXCEPTION 'Concedió acceso directo';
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
\echo 'OK: rutinas administrativas de patrimonio'