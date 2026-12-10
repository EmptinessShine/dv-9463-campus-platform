-- PostgreSQL least-privilege roles and password policy for dv-rassul-kadyrov-9463
-- Run as superuser (postgres):
--   psql -h <host> -U postgres -d campus -v admin_pw="'...'" -v rw_pw="'...'" -v ro_pw="'...'" -f app/sql/postgres_roles.sql

SET password_encryption = 'scram-sha-256';

CREATE OR REPLACE FUNCTION public.enforce_password_policy(pw TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
  IF pw IS NULL OR char_length(pw) < 12 THEN
    RAISE EXCEPTION 'Password policy violation: minimum length is 12 characters';
  END IF;
  IF pw !~ '[A-Z]' OR pw !~ '[a-z]' OR pw !~ '[0-9]' THEN
    RAISE EXCEPTION 'Password policy violation: must include upper, lower, and digit';
  END IF;
  IF pw !~ '[[:punct:]]' THEN
    RAISE EXCEPTION 'Password policy violation: at least one symbol is required';
  END IF;
  IF lower(pw) IN ('password', 'password123', '123456', 'admin123', 'postgres', 'changeme', 'narxoz') THEN
    RAISE EXCEPTION 'Password policy violation: password is too common';
  END IF;
  RETURN TRUE;
END;
$$;

CREATE OR REPLACE PROCEDURE public.set_role_password(target_role TEXT, new_pw TEXT)
LANGUAGE plpgsql
AS $$
BEGIN
  PERFORM public.enforce_password_policy(new_pw);
  EXECUTE format('ALTER ROLE %I WITH PASSWORD %L', target_role, new_pw);
END;
$$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'admin') THEN
    CREATE ROLE admin LOGIN CREATEROLE;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_rw') THEN
    CREATE ROLE app_rw LOGIN CONNECTION LIMIT 50;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_ro') THEN
    CREATE ROLE app_ro LOGIN CONNECTION LIMIT 10;
  END IF;
END
$$;

CALL public.set_role_password('admin', :admin_pw);
CALL public.set_role_password('app_rw', :rw_pw);
CALL public.set_role_password('app_ro', :ro_pw);

REVOKE ALL ON DATABASE campus FROM PUBLIC;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;

GRANT ALL ON DATABASE campus TO admin;
GRANT CONNECT ON DATABASE campus TO app_rw, app_ro;
GRANT USAGE, CREATE ON SCHEMA public TO admin;
GRANT USAGE ON SCHEMA public TO app_rw, app_ro;

CREATE TABLE IF NOT EXISTS public.items (
  id SERIAL PRIMARY KEY,
  title VARCHAR(200) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT (NOW() AT TIME ZONE 'utc'),
  attachment_key VARCHAR(300),
  attachment_name VARCHAR(200),
  attachment_type VARCHAR(100)
);
ALTER TABLE public.items OWNER TO admin;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_rw;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_rw;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO app_ro;

ALTER DEFAULT PRIVILEGES FOR ROLE admin IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO app_rw;
ALTER DEFAULT PRIVILEGES FOR ROLE admin IN SCHEMA public
  GRANT USAGE, SELECT ON SEQUENCES TO app_rw;
ALTER DEFAULT PRIVILEGES FOR ROLE admin IN SCHEMA public
  GRANT SELECT ON TABLES TO app_ro;
