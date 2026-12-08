-- Configuración local, ejecutada por el orquestador después del build.
\set ON_ERROR_STOP on
\getenv app_password RV_APP_PASSWORD
\getenv auth_password RV_AUTH_PASSWORD
\getenv admin_password RV_ADMIN_PASSWORD
SET password_encryption = 'scram-sha-256';
ALTER ROLE app_rv PASSWORD :'app_password';
ALTER ROLE app_rv_auth PASSWORD :'auth_password';
ALTER ROLE app_rv_admin PASSWORD :'admin_password';
CREATE EXTENSION IF NOT EXISTS pg_cron;
\ir ../database/jobs/incidencias-vencimientos.sql

-- Instalar primero los event triggers y habilitar auditoría para conexiones nuevas.
CREATE EXTENSION IF NOT EXISTS pgaudit;
ALTER DATABASE rutasvenezuela SET pgaudit.log = 'read,write,ddl,role,function';
