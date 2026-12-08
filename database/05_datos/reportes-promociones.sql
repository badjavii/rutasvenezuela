-- ============================================================
/**
 * @file database/05_datos/reportes-promociones.sql
 *
 * @brief Carga experiencias y credenciales para comparar su desempeño
 * en RP-2.
 *
 * @spec SDD-AC-06, SDD-AC-04, SDD-AC-03
 *
 * @dataset Una experiencia vinculada a DEMO-V-CRED-01; cuatro
 * actividades con tres ediciones cada una y tres credenciales por
 * edición (12 ediciones adicionales y 36 credenciales).
 *
 * @source Experiencias, códigos, importes y reservas ficticios de
 * demostración para V11 y V20.
 *
 * @dependencies credenciales-gestion.sql;
 * demo-dependencias-sebastian.sql; guias-contrataciones.sql;
 * rutas-gestion.sql; patrimonio-hitos.sql.
 *
 * @tables experiencia_turistica, promueve, dirige, transcurre, incluye,
 * ampara, incluye_comercio, credencial_digital, adquiere,
 * reserva_comercio, valida, reserva_hito
 *
 * @pre Ejecutar mediante build.sql después de crear las tablas, claves,
 * reglas y privilegios, y de cargar los conjuntos de datos requeridos.
 *
 * @details La primera experiencia conserva el destino y validador de la
 * reserva de defensa. La segunda muestra distribuye ediciones alrededor
 * de la semana de la reserva y combina credenciales canjeadas,
 * emitidas, vencidas y canceladas, con distintos montos y
 * beneficiarios. Los datos permiten comparar métricas de RP-2 por
 * promotor, guía y edición.
 *
 * @transaction Las sentencias participan en la transacción de
 * construcción. El cálculo temporal se ancla a la fecha de
 * DEMO-V-CRED-01, no al reloj de cada iteración. Los estados se
 * insertan explícitamente: su estado efectivo puede cambiar con el
 * tiempo.
 *
 * @note ON CONFLICT DO NOTHING evita sobrescribir filas; no garantiza
 * reconciliar ediciones o credenciales de una carga anterior.
 *
 * @see specs/actors-commerce/reportes-promociones/spec.md
 *
 * @see database/05_datos/credenciales-gestion.sql
 *
 * @see database/05_datos/demo-dependencias-sebastian.sql
 *
 * @see database/05_datos/guias-contrataciones.sql
 *
 * @see database/03_reglas/reportes-promociones.sql
 *
 * @see database/build.sql
 */
-- ============================================================

/**
 * @brief Vincular la reserva de defensa a una experiencia turística.
 *
 * @details El bloque obtiene la fecha de activación restando un día a
 * la fecha programada de DEMO-V-CRED-01. INTO STRICT exige exactamente
 * una credencial con esa clave. La experiencia se registra con precio
 * 20, cupo 8, descuento 0 y vencimiento siete días después de la
 * activación.
 *
 * El comercio J-DEMO-S-01 promueve la experiencia y el guía
 * RTN-DEMO-001 / LIC-CCS-101 la dirige. Se vinculan la Ruta histórica
 * de Caracas y su Centro histórico. ampara relaciona la credencial
 * existente con la experiencia; no reemplaza su titular, destino,
 * validador ni monto.
 *
 * @see credencial_digital
 *
 * @see experiencia_turistica
 *
 * @see ampara
 *
 * @see promueve
 *
 * @see dirige
 *
 * @see transcurre
 *
 * @see incluye
 */
DO $$
DECLARE
    visita CONSTANT text := 'Visita al centro histórico (demostración)';
    inicio date;
BEGIN
    /**
     * @brief Resolver la fecha de activación desde la reserva
     * existente.
     *
     * @details La fecha civil de la reserva se desplaza un día hacia
     * atrás. La búsqueda por código debe devolver exactamente una fila;
     * STRICT evita generar la experiencia con una fecha de referencia
     * ausente.
     *
     * @see credencial_digital
     */
    SELECT fecha_hora_programada::date - 1 INTO STRICT inicio
    FROM rutasvzla.credencial_digital WHERE codigo_credencial='DEMO-V-CRED-01';
    /**
     * @brief Crear la edición de defensa y sus relaciones.
     *
     * @details La clave de la experiencia se compone de título y fecha
     * de activación. Las inserciones siguientes conservan esa clave al
     * vincular promotor, guía, ruta, hito y credencial. Cada conflicto
     * se omite sin actualizar la edición existente.
     *
     * @see experiencia_turistica
     */
    INSERT INTO rutasvzla.experiencia_turistica VALUES
        (visita,inicio,'Visita guiada al centro histórico',20,8,0,inicio+7,NULL) ON CONFLICT DO NOTHING;
    INSERT INTO rutasvzla.promueve VALUES (visita,inicio,'J-DEMO-S-01') ON CONFLICT DO NOTHING;
    INSERT INTO rutasvzla.dirige VALUES (visita,inicio,'RTN-DEMO-001','LIC-CCS-101') ON CONFLICT DO NOTHING;
    INSERT INTO rutasvzla.transcurre VALUES (visita,inicio,'Distrito Capital','Libertador','Ruta histórica de Caracas') ON CONFLICT DO NOTHING;
    INSERT INTO rutasvzla.incluye VALUES (visita,inicio,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración') ON CONFLICT DO NOTHING;
    INSERT INTO rutasvzla.ampara VALUES ('DEMO-V-CRED-01',visita,inicio) ON CONFLICT DO NOTHING;
END;
$$;

/**
 * @brief Construir ediciones y reservas para comparar el desempeño.
 *
 * @details El lunes de referencia se obtiene con date_trunc sobre la
 * fecha programada menos un día. Se consultan los identificadores de
 * cuenta del guía y del comercio con INTO STRICT.
 *
 * Los bucles forman el producto de cuatro actividades por tres
 * temporadas y tres grupos: doce ediciones y 36 credenciales. Las
 * ediciones comparten ruta y destinos, pero difieren en título,
 * activación, precio y código de promoción. Los códigos de credencial
 * se generan de forma determinista a partir de actividad, temporada y
 * grupo.
 *
 * Los estados almacenados y las fechas permiten contrastar distintos
 * resultados de RP-2; las métricas dependen de las reglas de negocio y
 * del estado efectivo al consultar, no solo de los valores iniciales.
 *
 * @see fn_desempeno_experiencias
 *
 * @see fn_mis_experiencias
 *
 * @see fn_estado_credencial
 *
 * @see credenciales-gestion.sql
 */
DO $$
DECLARE
    lunes date;
    inicio date;
    actividad record;
    temporada record;
    codigo text;
    estado text;
    fecha_visita date;
    guia_id integer;
    comercio_id integer;
BEGIN
    /**
     * @brief Establecer el lunes de referencia y resolver los
     * validadores.
     *
     * @details date_trunc devuelve el comienzo de la semana de la fecha
     * de activación de referencia. Se convierte a DATE para sumar días
     * enteros. Las cuentas se resuelven por las claves naturales del
     * guía y del comercio, no mediante números de cuenta fijos.
     *
     * @see cuenta_guia
     *
     * @see cuenta_comercio
     */
    SELECT date_trunc('week', fecha_hora_programada - interval '1 day')::date INTO STRICT lunes
    FROM rutasvzla.credencial_digital WHERE codigo_credencial='DEMO-V-CRED-01';
    SELECT id_cuenta INTO STRICT guia_id FROM rutasvzla.cuenta_guia
    WHERE rtn='RTN-DEMO-001' AND codigo_licencia='LIC-CCS-101';
    SELECT id_cuenta INTO STRICT comercio_id FROM rutasvzla.cuenta_comercio WHERE rif_juridico='J-DEMO-S-01';

    /**
     * @brief Definir las cuatro actividades y sus precios base.
     *
     * @details Las claves A a D forman parte de los identificadores de
     * demostración. Los precios 15, 20, 25 y 30 permiten comparar
     * importes sin modificar la estructura del producto turístico.
     *
     * @see experiencia_turistica
     */
    FOR actividad IN SELECT * FROM (VALUES
        ('A','Caracas · Arquitectura de Catedral',15),
        ('B','Caracas · Memorias de la Plaza Bolívar',20),
        ('C','Caracas · Fotografía del casco histórico',25),
        ('D','Caracas · Café y crónicas de la ciudad',30)
    ) AS actividades(clave,titulo,precio) LOOP
        /**
         * @brief Construir tres ediciones de cada actividad.
         *
         * @details Los desplazamientos de -35, -7 y 21 días respecto al
         * lunes de referencia son múltiplos de siete, por lo que cada
         * edición comienza un lunes. Cada una vence 20 días después de
         * su activación.
         *
         * @see experiencia_turistica
         */
        FOR temporada IN SELECT * FROM (VALUES
            (1,-35), (2,-7), (3,21)
        ) AS temporadas(numero,dias_desde_lunes) LOOP
            inicio := lunes + temporada.dias_desde_lunes;
            /**
             * @brief Registrar la edición con su clave compuesta.
             *
             * @details Cada combinación de actividad y temporada
             * determina una fecha de activación y el código CCS
             * correspondiente. El cupo es 8 y el descuento es 0 en
             * todas las ediciones. Las asociaciones siguientes vinculan
             * la edición con el comercio, el guía, la ruta y los
             * destinos de demostración.
             *
             * @see promueve
             *
             * @see dirige
             *
             * @see transcurre
             *
             * @see incluye
             *
             * @see incluye_comercio
             */
            INSERT INTO rutasvzla.experiencia_turistica
                VALUES (actividad.titulo,inicio,'Recorrido guiado por Catedral con parada en el café de la plaza.',
                        actividad.precio,8,0,inicio+20,'CCS-' || actividad.clave || temporada.numero)
                ON CONFLICT DO NOTHING;
            INSERT INTO rutasvzla.promueve VALUES (actividad.titulo,inicio,'J-DEMO-S-01') ON CONFLICT DO NOTHING;
            INSERT INTO rutasvzla.dirige VALUES (actividad.titulo,inicio,'RTN-DEMO-001','LIC-CCS-101') ON CONFLICT DO NOTHING;
            INSERT INTO rutasvzla.transcurre VALUES (actividad.titulo,inicio,'Distrito Capital','Libertador','Ruta histórica de Caracas') ON CONFLICT DO NOTHING;
            INSERT INTO rutasvzla.incluye VALUES (actividad.titulo,inicio,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración') ON CONFLICT DO NOTHING;
            INSERT INTO rutasvzla.incluye_comercio VALUES (actividad.titulo,inicio,'J-DEMO-S-01') ON CONFLICT DO NOTHING;

            /**
             * @brief Generar tres credenciales para cada edición.
             *
             * @details El código concatena DEMORP2, clave de actividad,
             * número de temporada y grupo. La fecha programada es el
             * lunes de activación, excepto para el grupo 2, que se
             * desplaza 14 días. Las citas se fijan a las 11:00. El
             * número de beneficiarios coincide con el grupo y el monto
             * es el precio base multiplicado por ese número.
             *
             * @see credencial_digital
             */
            FOR grupo IN 1..3 LOOP
                codigo := 'DEMORP2' || actividad.clave || temporada.numero || grupo;
                fecha_visita := inicio;
                IF grupo = 2 THEN fecha_visita := inicio+14; END IF;
                /**
                 * @brief Distribuir los estados almacenados de las
                 * credenciales.
                 *
                 * @details El grupo 3 siempre queda cancelado. El grupo
                 * 1 de las dos primeras temporadas queda canjeado. El
                 * grupo 2 de la primera temporada queda vencido. Los
                 * demás casos quedan emitidos. En las 36 credenciales
                 * se esperan 12 canceladas, ocho canjeadas, cuatro
                 * vencidas y doce emitidas, antes de aplicar el cálculo
                 * de estado vigente.
                 *
                 * @see fn_estado_credencial
                 */
                estado := CASE
                    WHEN grupo=3 THEN 'cancelado'
                    WHEN grupo=1 AND temporada.numero<3 THEN 'canjeado'
                    WHEN temporada.numero=1 THEN 'vencido'
                    ELSE 'emitido' END;
                INSERT INTO rutasvzla.credencial_digital VALUES
                    (codigo,fecha_visita+time '11:00',actividad.precio*grupo,grupo,estado) ON CONFLICT DO NOTHING;
                INSERT INTO rutasvzla.adquiere VALUES (codigo,'DEMO-S-V' || grupo) ON CONFLICT DO NOTHING;
                INSERT INTO rutasvzla.ampara VALUES (codigo,actividad.titulo,inicio) ON CONFLICT DO NOTHING;
                /**
                 * @brief Asignar destino y validador según el grupo.
                 *
                 * @details El grupo 2 reserva el café y utiliza la
                 * cuenta del comercio como validador. Los grupos 1 y 3
                 * reservan el Centro histórico y utilizan la cuenta del
                 * guía. Las reservas comerciales se programan en lunes
                 * a las 11:00, dentro de la franja cargada para el
                 * café.
                 *
                 * @see reserva_comercio
                 *
                 * @see reserva_hito
                 *
                 * @see valida
                 */
                IF grupo=2 THEN
                    INSERT INTO rutasvzla.reserva_comercio VALUES (codigo,'J-DEMO-S-01') ON CONFLICT DO NOTHING;
                    INSERT INTO rutasvzla.valida VALUES (codigo,comercio_id) ON CONFLICT DO NOTHING;
                ELSE
                    INSERT INTO rutasvzla.reserva_hito VALUES (codigo,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración') ON CONFLICT DO NOTHING;
                    INSERT INTO rutasvzla.valida VALUES (codigo,guia_id) ON CONFLICT DO NOTHING;
                END IF;
            END LOOP;
        END LOOP;
    END LOOP;
END;
$$;