-- 01_tablas/actores-identidades.sql · Responsable: Valeria Loreto
-- Tablas: cuenta, visitante, cuenta_visitante, funcionario, cuenta_funcionario, pertenece_a, administrador, cuenta_administrador
-- Spec: specs/actors-commerce/actores-identidades/spec.md (sección 5)
-- CREATE TABLE con clave primaria, NOT NULL, UNIQUE y CHECK simples, sin claves foráneas.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Implementación adelantada por Javier; autoría de la capacidad: Valeria.
CREATE TABLE cuenta (
    id_cuenta INTEGER GENERATED ALWAYS AS IDENTITY,
    contrasena TEXT NOT NULL,
    CONSTRAINT pk_cuenta PRIMARY KEY (id_cuenta)
);

CREATE TABLE visitante (
    cedula_pasaporte VARCHAR(30) NOT NULL,
    nombres VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    pais_origen VARCHAR(100) NOT NULL,
    idioma_nativo VARCHAR(100) NOT NULL,
    telefono_emergencia VARCHAR(30) NOT NULL,
    grupo_sanguineo VARCHAR(30) NOT NULL,
    accesibilidad VARCHAR(100) NOT NULL,
    CONSTRAINT pk_visitante PRIMARY KEY (cedula_pasaporte),
    -- RR-120
    CONSTRAINT ck_visitante_grupo_sanguineo CHECK (grupo_sanguineo IN ('A+','A-','B+','B-','AB+','AB-','O+','O-'))
);

CREATE TABLE funcionario (
    cedula_funcionario VARCHAR(30) NOT NULL,
    nombre_funcionario VARCHAR(100) NOT NULL,
    cargo VARCHAR(100) NOT NULL,
    CONSTRAINT pk_funcionario PRIMARY KEY (cedula_funcionario)
);

CREATE TABLE administrador (
    cedula_admin VARCHAR(30) NOT NULL,
    correo VARCHAR(254) NOT NULL,
    CONSTRAINT pk_administrador PRIMARY KEY (cedula_admin)
);

-- RR-46
CREATE TABLE cuenta_visitante (
    cedula_pasaporte VARCHAR(30) NOT NULL,
    id_cuenta INTEGER NOT NULL,
    CONSTRAINT pk_cuenta_visitante PRIMARY KEY (cedula_pasaporte),
    CONSTRAINT uq_cuenta_visitante_cuenta UNIQUE (id_cuenta)
);

-- RR-49
CREATE TABLE cuenta_funcionario (
    cedula_funcionario VARCHAR(30) NOT NULL,
    id_cuenta INTEGER NOT NULL,
    CONSTRAINT pk_cuenta_funcionario PRIMARY KEY (cedula_funcionario),
    CONSTRAINT uq_cuenta_funcionario_cuenta UNIQUE (id_cuenta)
);

-- RR-51
CREATE TABLE cuenta_administrador (
    cedula_admin VARCHAR(30) NOT NULL,
    id_cuenta INTEGER NOT NULL,
    CONSTRAINT pk_cuenta_administrador PRIMARY KEY (cedula_admin),
    CONSTRAINT uq_cuenta_administrador_cuenta UNIQUE (id_cuenta)
);

-- RR-50
CREATE TABLE pertenece_a (
    cedula_funcionario VARCHAR(30) NOT NULL,
    rif_institucional VARCHAR(30) NOT NULL,
    CONSTRAINT pk_pertenece_a PRIMARY KEY (cedula_funcionario)
);
