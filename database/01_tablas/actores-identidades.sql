-- ============================================================
/**
 * @file database/01_tablas/actores-identidades.sql
 * @author Valeria Loreto
 * @brief Identidades lógicas de acceso y asociaciones de actores.
 * @spec SDD-AC-01
 *
 * @tables
 * 1. cuenta
 * 2. visitante
 * 3. funcionario
 * 4. administrador
 * 5. pertenece_a
 * 6. cuenta_visitante
 * 7. cuenta_funcionario
 * 8. cuenta_administrador
 *
 * @note Las claves foráneas se incorporan en la fase 02.
 * Las comprobaciones entre relaciones se completan en la fase 03.
 * Los privilegios se definen en la fase 04.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 * @details Prioriza rutasvzla y sitúa pg_temp al final de los esquemas explícitos para la
 * resolución de relaciones y tipos.
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog y pg_temp.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path = rutasvzla, pg_temp;

/**
 * @brief Identidad lógica de acceso; almacena el hash de contraseña.
 * @restriction RR-61
 *
 * @details El gestor genera la clave lógica. La pertenencia a exactamente uno de los seis
 * tipos de actor requiere reglas entre relaciones.
 *
 * @security El atributo contrasena almacena el hash generado por las rutinas; text no
 * valida el algoritmo.
 */
CREATE TABLE cuenta (
    id_cuenta integer GENERATED ALWAYS AS IDENTITY CONSTRAINT pk_cuenta PRIMARY KEY,
    contrasena text NOT NULL
);

/**
 * @brief Datos de identificación y asistencia del visitante.
 * @restriction RR-62, RR-120
 *
 * @details La cédula o pasaporte identifica al visitante. El CHECK limita los grupos
 * ABO/Rh; la cuenta obligatoria se comprueba aparte.
 *
 * @security Grupo sanguíneo, accesibilidad y teléfono de emergencia requieren acceso
 * restringido.
 */
CREATE TABLE visitante (
    cedula_pasaporte varchar(30) CONSTRAINT pk_visitante PRIMARY KEY,
    nombres varchar(100) NOT NULL,
    apellidos varchar(100) NOT NULL,
    pais_origen varchar(100) NOT NULL,
    idioma_nativo varchar(100) NOT NULL,
    telefono_emergencia varchar(30) NOT NULL,
    grupo_sanguineo varchar(30) NOT NULL,
    accesibilidad varchar(100) NOT NULL,

    -- RR-120: Ocho grupos ABO con factor Rh.
    CONSTRAINT ck_visitante_grupo_sanguineo CHECK (
        grupo_sanguineo IN ('O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-')
    )
);

/**
 * @brief Identificación y cargo del funcionario.
 * @restriction RR-64, RR-68
 *
 * @details La cédula identifica al funcionario; cuenta y adscripción institucional se
 * exigen mediante otras relaciones.
 */
CREATE TABLE funcionario (
    cedula_funcionario varchar(30) CONSTRAINT pk_funcionario PRIMARY KEY,
    nombre_funcionario varchar(100) NOT NULL,
    cargo varchar(100) NOT NULL
);

/**
 * @brief Identificación y correo del administrador.
 * @restriction RR-65
 *
 * @details La cédula es clave primaria; el correo es obligatorio, no único. La cuenta se
 * comprueba aparte.
 */
CREATE TABLE administrador (
    cedula_admin varchar(30) CONSTRAINT pk_administrador PRIMARY KEY,
    correo varchar(254) NOT NULL
);

/**
 * @brief Asocia al funcionario con su institución.
 * @restriction RR-50, RR-68
 *
 * @details La PK limita a una institución por funcionario y el RIF es obligatorio; la
 * participación total se verifica aparte.
 */
CREATE TABLE pertenece_a (
    cedula_funcionario varchar(30) CONSTRAINT pk_pertenece_a PRIMARY KEY,
    rif_institucional varchar(30) NOT NULL
);

/**
 * @brief Asocia la cuenta lógica con el actor visitante.
 * @restriction RR-46, RR-62, RR-61
 *
 * @details PK por visitante; id_cuenta obligatorio y único en esta relación. La
 * exclusividad global se verifica aparte.
 */
CREATE TABLE cuenta_visitante (
    cedula_pasaporte varchar(30) CONSTRAINT pk_cuenta_visitante PRIMARY KEY,
    id_cuenta integer NOT NULL CONSTRAINT uq_cuenta_visitante_cuenta UNIQUE
);

/**
 * @brief Asocia la cuenta lógica con el actor funcionario.
 * @restriction RR-49, RR-64, RR-61
 *
 * @details PK por funcionario; id_cuenta obligatorio y único en esta relación. La
 * exclusividad global se verifica aparte.
 */
CREATE TABLE cuenta_funcionario (
    cedula_funcionario varchar(30) CONSTRAINT pk_cuenta_funcionario PRIMARY KEY,
    id_cuenta integer NOT NULL CONSTRAINT uq_cuenta_funcionario_cuenta UNIQUE
);

/**
 * @brief Asocia la cuenta lógica con el actor administrador.
 * @restriction RR-51, RR-65, RR-61
 *
 * @details PK por administrador; id_cuenta obligatorio y único en esta relación. La
 * exclusividad global se verifica aparte.
 */
CREATE TABLE cuenta_administrador (
    cedula_admin varchar(30) CONSTRAINT pk_cuenta_administrador PRIMARY KEY,
    id_cuenta integer NOT NULL CONSTRAINT uq_cuenta_administrador_cuenta UNIQUE
);
