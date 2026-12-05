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
