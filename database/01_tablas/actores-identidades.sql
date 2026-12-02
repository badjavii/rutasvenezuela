-- Identidades de actores · Valeria Loreto · issue #34
SET search_path = rutasvzla, pg_temp;

CREATE TABLE cuenta (
    id_cuenta integer GENERATED ALWAYS AS IDENTITY CONSTRAINT pk_cuenta PRIMARY KEY,
    contrasena text NOT NULL
);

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

CREATE TABLE funcionario (
    cedula_funcionario varchar(30) CONSTRAINT pk_funcionario PRIMARY KEY,
    nombre_funcionario varchar(100) NOT NULL,
    cargo varchar(100) NOT NULL
);

CREATE TABLE administrador (
    cedula_admin varchar(30) CONSTRAINT pk_administrador PRIMARY KEY,
    correo varchar(254) NOT NULL
);

-- RR-50
CREATE TABLE pertenece_a (
    cedula_funcionario varchar(30) CONSTRAINT pk_pertenece_a PRIMARY KEY,
    rif_institucional varchar(30) NOT NULL
);

-- RR-46
CREATE TABLE cuenta_visitante (
    cedula_pasaporte varchar(30) CONSTRAINT pk_cuenta_visitante PRIMARY KEY,
    id_cuenta integer NOT NULL CONSTRAINT uq_cuenta_visitante_cuenta UNIQUE
);

-- RR-49
CREATE TABLE cuenta_funcionario (
    cedula_funcionario varchar(30) CONSTRAINT pk_cuenta_funcionario PRIMARY KEY,
    id_cuenta integer NOT NULL CONSTRAINT uq_cuenta_funcionario_cuenta UNIQUE
);

-- RR-51
CREATE TABLE cuenta_administrador (
    cedula_admin varchar(30) CONSTRAINT pk_cuenta_administrador PRIMARY KEY,
    id_cuenta integer NOT NULL CONSTRAINT uq_cuenta_administrador_cuenta UNIQUE
);
