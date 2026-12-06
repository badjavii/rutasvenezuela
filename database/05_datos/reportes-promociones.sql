-- ============================================================
/**
 * @file database/05_datos/reportes-promociones.sql
 * @brief Carga experiencias y credenciales para demostrar el desempeño de promociones.
 * @spec SDD-AC-06, SDD-AC-04, SDD-AC-03
 * @dataset Vincula la reserva de defensa a una experiencia y carga ediciones ficticias para
 * V11 y V20.
 * @dependencies credenciales-gestion, demo-dependencias-sebastian, guias-contrataciones,
 * rutas-gestion, patrimonio-hitos.
 * @tables rutasvzla.experiencia_turistica, rutasvzla.promueve, rutasvzla.dirige,
 * rutasvzla.transcurre, rutasvzla.incluye, rutasvzla.ampara, rutasvzla.incluye_comercio,
 * rutasvzla.credencial_digital, rutasvzla.adquiere, rutasvzla.reserva_comercio,
 * rutasvzla.valida, rutasvzla.reserva_hito
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 */
-- ============================================================

-- RP-2. La reserva de defensa se mantiene en su hito original y ampara
-- una visita del comercio y el guía de Caracas que ya existen en el catálogo.
DO $$
DECLARE
    visita CONSTANT text := 'Visita al centro histórico (demostración)';
    inicio date;
BEGIN
    SELECT fecha_hora_programada::date - 1 INTO STRICT inicio
    FROM rutasvzla.credencial_digital WHERE codigo_credencial='DEMO-V-CRED-01';
    INSERT INTO rutasvzla.experiencia_turistica VALUES
        (visita,inicio,'Visita guiada al centro histórico',20,8,0,inicio+7,NULL) ON CONFLICT DO NOTHING;
    INSERT INTO rutasvzla.promueve VALUES (visita,inicio,'J-DEMO-S-01') ON CONFLICT DO NOTHING;
    INSERT INTO rutasvzla.dirige VALUES (visita,inicio,'RTN-DEMO-001','LIC-CCS-101') ON CONFLICT DO NOTHING;
    INSERT INTO rutasvzla.transcurre VALUES (visita,inicio,'Distrito Capital','Libertador','Ruta histórica de Caracas') ON CONFLICT DO NOTHING;
    INSERT INTO rutasvzla.incluye VALUES (visita,inicio,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración') ON CONFLICT DO NOTHING;
    INSERT INTO rutasvzla.ampara VALUES ('DEMO-V-CRED-01',visita,inicio) ON CONFLICT DO NOTHING;
END;
$$;

-- Muestra ficticia para paginar en V11 y comparar ediciones en V20. Las citas
-- comerciales son los lunes a las 11:00, dentro del horario del café de defensa.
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
    SELECT date_trunc('week', fecha_hora_programada - interval '1 day')::date INTO STRICT lunes
    FROM rutasvzla.credencial_digital WHERE codigo_credencial='DEMO-V-CRED-01';
    SELECT id_cuenta INTO STRICT guia_id FROM rutasvzla.cuenta_guia
    WHERE rtn='RTN-DEMO-001' AND codigo_licencia='LIC-CCS-101';
    SELECT id_cuenta INTO STRICT comercio_id FROM rutasvzla.cuenta_comercio WHERE rif_juridico='J-DEMO-S-01';

    FOR actividad IN SELECT * FROM (VALUES
        ('A','Caracas · Arquitectura de Catedral',15),
        ('B','Caracas · Memorias de la Plaza Bolívar',20),
        ('C','Caracas · Fotografía del casco histórico',25),
        ('D','Caracas · Café y crónicas de la ciudad',30)
    ) AS actividades(clave,titulo,precio) LOOP
        FOR temporada IN SELECT * FROM (VALUES
            (1,-35), (2,-7), (3,21)
        ) AS temporadas(numero,dias_desde_lunes) LOOP
            inicio := lunes + temporada.dias_desde_lunes;
            INSERT INTO rutasvzla.experiencia_turistica
                VALUES (actividad.titulo,inicio,'Recorrido guiado por Catedral con parada en el café de la plaza.',
                        actividad.precio,8,0,inicio+20,'CCS-' || actividad.clave || temporada.numero)
                ON CONFLICT DO NOTHING;
            INSERT INTO rutasvzla.promueve VALUES (actividad.titulo,inicio,'J-DEMO-S-01') ON CONFLICT DO NOTHING;
            INSERT INTO rutasvzla.dirige VALUES (actividad.titulo,inicio,'RTN-DEMO-001','LIC-CCS-101') ON CONFLICT DO NOTHING;
            INSERT INTO rutasvzla.transcurre VALUES (actividad.titulo,inicio,'Distrito Capital','Libertador','Ruta histórica de Caracas') ON CONFLICT DO NOTHING;
            INSERT INTO rutasvzla.incluye VALUES (actividad.titulo,inicio,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración') ON CONFLICT DO NOTHING;
            INSERT INTO rutasvzla.incluye_comercio VALUES (actividad.titulo,inicio,'J-DEMO-S-01') ON CONFLICT DO NOTHING;

            FOR grupo IN 1..3 LOOP
                codigo := 'DEMORP2' || actividad.clave || temporada.numero || grupo;
                fecha_visita := inicio;
                IF grupo = 2 THEN fecha_visita := inicio+14; END IF;
                estado := CASE
                    WHEN grupo=3 THEN 'cancelado'
                    WHEN grupo=1 AND temporada.numero<3 THEN 'canjeado'
                    WHEN temporada.numero=1 THEN 'vencido'
                    ELSE 'emitido' END;
                INSERT INTO rutasvzla.credencial_digital VALUES
                    (codigo,fecha_visita+time '11:00',actividad.precio*grupo,grupo,estado) ON CONFLICT DO NOTHING;
                INSERT INTO rutasvzla.adquiere VALUES (codigo,'DEMO-S-V' || grupo) ON CONFLICT DO NOTHING;
                INSERT INTO rutasvzla.ampara VALUES (codigo,actividad.titulo,inicio) ON CONFLICT DO NOTHING;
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
