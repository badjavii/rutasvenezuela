-- Configuración local, ejecutada por el orquestador después del build.
\set ON_ERROR_STOP on
\getenv app_password RV_APP_PASSWORD
SET password_encryption = 'scram-sha-256';
ALTER ROLE app_rv PASSWORD :'app_password';
CREATE EXTENSION IF NOT EXISTS pg_cron;
\ir ../database/jobs/incidencias-vencimientos.sql
