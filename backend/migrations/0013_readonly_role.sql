-- Read-only роль PostgreSQL для endpoint /raw-sql.
-- Создаётся, если не существует. Пароль задан в config/.env.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'gts_readonly') THEN
        CREATE ROLE gts_readonly LOGIN PASSWORD 'gts_readonly_password';
    END IF;
END
$$;

-- Доступ к схеме public — только SELECT.
GRANT CONNECT ON DATABASE telecom_gts TO gts_readonly;
GRANT USAGE   ON SCHEMA public         TO gts_readonly;
GRANT SELECT  ON ALL TABLES IN SCHEMA public TO gts_readonly;
GRANT SELECT  ON ALL SEQUENCES IN SCHEMA public TO gts_readonly;

-- Будущие таблицы тоже автоматически открываются на чтение.
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES    TO gts_readonly;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON SEQUENCES TO gts_readonly;
