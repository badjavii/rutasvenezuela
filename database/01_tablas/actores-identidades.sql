-- ============================================================
/**
 * @file database/01_tablas/actores-identidades.sql
 * @author Valeria Loreto
 * @brief Relaciones y restricciones de actores identidades.
 * @note Las claves foráneas se incorporan en la fase 02.
 */
-- ============================================================

-- Identidades de actores · Valeria Loreto · issue #34
SET search_path = rutasvzla, pg_temp;

-- ------------------------------------------------------------
/**
 * @brief Identidad lógica de acceso; almacena el hash de contraseña.
 */
CREATE TABLE cuenta (
    id_cuenta integer GENERATED ALWAYS AS IDENTITY CONSTRAINT pk_cuenta PRIMARY KEY,
    contrasena text NOT NULL
);

-- ------------------------------------------------------------
/**
 * @brief Datos de identificación y asistencia del visitante.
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

    -- RR-120
    CONSTRAINT ck_visitante_grupo_sanguineo CHECK (
        grupo_sanguineo IN ('O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-')
    )
);

-- ------------------------------------------------------------
/**
 * @brief Identificación y cargo del funcionario.
 */
CREATE TABLE funcionario (
    cedula_funcionario varchar(30) CONSTRAINT pk_funcionario PRIMARY KEY,
    nombre_funcionario varchar(100) NOT NULL,
    cargo varchar(100) NOT NULL
);

-- ------------------------------------------------------------
/**
 * @brief Identificación y correo del administrador.
 */
CREATE TABLE administrador (
    cedula_admin varchar(30) CONSTRAINT pk_administrador PRIMARY KEY,
    correo varchar(254) NOT NULL
);

-- RR-50
-- ------------------------------------------------------------
/**
 * @brief Asocia al funcionario con su institución.
 */
CREATE TABLE pertenece_a (
    cedula_funcionario varchar(30) CONSTRAINT pk_pertenece_a PRIMARY KEY,
    rif_institucional varchar(30) NOT NULL
);

-- RR-46
-- ------------------------------------------------------------
/**
 * @brief Asocia la cuenta lógica con el actor visitante.
 */
CREATE TABLE cuenta_visitante (
    cedula_pasaporte varchar(30) CONSTRAINT pk_cuenta_visitante PRIMARY KEY,
    id_cuenta integer NOT NULL CONSTRAINT uq_cuenta_visitante_cuenta UNIQUE
);

-- RR-49
-- ------------------------------------------------------------
/**
 * @brief Asocia la cuenta lógica con el actor funcionario.
 */
CREATE TABLE cuenta_funcionario (
    cedula_funcionario varchar(30) CONSTRAINT pk_cuenta_funcionario PRIMARY KEY,
    id_cuenta integer NOT NULL CONSTRAINT uq_cuenta_funcionario_cuenta UNIQUE
);

-- RR-51
-- ------------------------------------------------------------
/**
 * @brief Asocia la cuenta lógica con el actor administrador.
 */
CREATE TABLE cuenta_administrador (
    cedula_admin varchar(30) CONSTRAINT pk_cuenta_administrador PRIMARY KEY,
    id_cuenta integer NOT NULL CONSTRAINT uq_cuenta_administrador_cuenta UNIQUE
);
