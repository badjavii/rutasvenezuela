-- ============================================================
/**
 * @file database/05_datos/instituciones-entes.sql
 *
 * @author Javier Otero
 *
 * @brief Puebla instituciones públicas de demostración y su ámbito de
 * competencia.
 *
 * @spec SDD-TP-03
 *
 * @dataset Cinco entes (dos estadales, dos municipales y uno nacional)
 * con cinco cuentas y ocho asociaciones territoriales.
 *
 * @source RIF, denominaciones, enlaces y decretos ficticios; claves
 * territoriales tomadas del catálogo del proyecto.
 *
 * @dependencies territorio-catalogo.sql (municipios); tablas de cuentas
 * y función fn_hash_contrasena_ente de
 * 03_reglas/instituciones-entes.sql.
 *
 * @tables ente_publico, cuenta, cuenta_ente_publico, competencia
 *
 * @pre Ejecutar mediante build.sql, después de las fases 01 a 04 y en
 * el orden de carga definido allí, con los privilegios de construcción.
 *
 * @details Incluye instituciones de los tres niveles administrativos
 * para mostrar las restricciones territoriales de RR-82. Los RIF DEMO-J
 * son reutilizados por las cargas de funcionarios e incidencias.
 *
 * @security Se generan contraseñas aleatorias no conservadas y se
 * almacena su hash mediante fn_hash_contrasena_ente. No se representan
 * instituciones reales.
 *
 * @transaction La carga participa en la transacción de build.sql. Las
 * restricciones inmediatas se aplican durante las escrituras; las
 * diferidas inicialmente se comprueban al confirmar, salvo SET
 * CONSTRAINTS.
 *
 * @note Requiere una construcción limpia: no hay tratamiento de
 * conflictos en las inserciones de entes y competencias.
 *
 * @see specs/territory-heritage/instituciones-entes/spec.md
 *
 * @see database/build.sql
 *
 * @see database/03_reglas/instituciones-entes.sql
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
 * @brief Registro institucional y de cuentas (RR-17 y RR-61).
 *
 * @details Se recorren cinco instituciones con distintos niveles. Cada
 * INSERT de cuenta retorna el identificador generado para
 * cuenta_ente_publico, evitando utilizar números de cuenta
 * preestablecidos.
 *
 * La denominación, enlace y decreto son simulados. El identificador
 * devuelto por la cuenta se vincula al RIF institucional; no se asignan
 * roles de conexión mediante este bloque.
 *
 * @see ente_publico
 *
 * @see cuenta
 *
 * @see cuenta_ente_publico
 */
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

/**
 * @brief Asignación territorial (RR-82).
 *
 * @details Los entes municipales DEMO-J-002 y DEMO-J-004 tienen un
 * municipio cada uno; los estadales DEMO-J-001 y DEMO-J-005 cubren dos
 * municipios de Miranda; el nacional DEMO-J-003 cubre municipios de
 * Lara y Falcón. Estas filas permiten distinguir competencias y filtrar
 * reportes institucionales.
 *
 * Las ocho filas vinculan municipios ya existentes. La cobertura
 * municipal, estadal y nacional sirve de base para filtrar incidencias
 * y los reportes RP-1 y RP-3 según la institución.
 *
 * @see competencia
 *
 * @see fn_rls_institucion
 *
 * @see fn_reporte_conservacion
 *
 * @see fn_reporte_afluencia
 */
INSERT INTO competencia VALUES
    ('DEMO-J-001','Miranda','Chacao'),
    ('DEMO-J-001','Miranda','Baruta'),
    ('DEMO-J-002','Distrito Capital','Libertador'),
    ('DEMO-J-003','Lara','Iribarren'),
    ('DEMO-J-003','Falcón','Miranda'),
    ('DEMO-J-004','Zulia','Maracaibo'),
    ('DEMO-J-005','Miranda','Sucre'),
    ('DEMO-J-005','Miranda','Brión');