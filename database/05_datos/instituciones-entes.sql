-- ============================================================
/**
 * @file database/05_datos/instituciones-entes.sql
 * @author Javier Otero
 * @brief Carga instituciones ficticias y su competencia territorial.
 * @spec SDD-TP-03
 * @dataset Cinco entes de nivel municipal, estadal o nacional, con cuenta y competencia.
 * @dependencies territorio-catalogo, cuentas y rutinas de hash de fase 03.
 * @tables ente_publico, cuenta, cuenta_ente_publico, competencia
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 * @security No se publican contraseñas; los entes no representan instituciones reales.
 * @note Las contraseñas aleatorias no se guardan ni se publican. Solo datos de demostración;
 * no representan entidades reales.
 */
-- ============================================================

SET LOCAL search_path TO rutasvzla, pg_catalog;

-- Crear la cuenta obligatoria de cada ente y su asociación, RR-17 y RR-61.
DO $$
DECLARE
    v_ente RECORD;
    v_cuenta INTEGER;
BEGIN
    FOR v_ente IN SELECT * FROM (VALUES
        ('DEMO-J-001','Instituto patrimonial de demostración','estadal'),
        ('DEMO-J-002','Centro municipal de cultura de demostración','municipal'),
        ('DEMO-J-003','Red nacional patrimonial de demostración','nacional'),
        ('DEMO-J-004','Oficina turística municipal de demostración','municipal'),
        ('DEMO-J-005','Instituto regional de patrimonio de demostración','estadal')
    ) AS x(rif,nombre,nivel)
    LOOP
        INSERT INTO ente_publico VALUES(v_ente.rif,v_ente.nombre,v_ente.nivel,'Enlace ficticio','DEMO-'||v_ente.rif);
        INSERT INTO cuenta(contrasena) VALUES(fn_hash_contrasena_ente(gen_random_uuid()::text)) RETURNING id_cuenta INTO v_cuenta;
        INSERT INTO cuenta_ente_publico VALUES(v_ente.rif,v_cuenta);
    END LOOP;
END;
$$;

-- RR-82: municipal = un municipio; estadal = un estado; nacional = varios.
INSERT INTO competencia VALUES
    ('DEMO-J-001','Miranda','Chacao'),
    ('DEMO-J-001','Miranda','Baruta'),
    ('DEMO-J-002','Distrito Capital','Libertador'),
    ('DEMO-J-003','Lara','Iribarren'),
    ('DEMO-J-003','Falcón','Miranda'),
    ('DEMO-J-004','Zulia','Maracaibo'),
    ('DEMO-J-005','Miranda','Sucre'),
    ('DEMO-J-005','Miranda','Brión');
