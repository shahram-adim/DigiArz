DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='anon') THEN CREATE ROLE anon; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role; END IF;
END
$roles$;
CREATE SCHEMA IF NOT EXISTS extensions;
CREATE SCHEMA IF NOT EXISTS private;
CREATE SCHEMA IF NOT EXISTS vault;
CREATE SCHEMA IF NOT EXISTS cron;
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

CREATE TABLE vault.secrets(id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),name text UNIQUE NOT NULL,secret text NOT NULL,description text);
CREATE VIEW vault.decrypted_secrets AS SELECT name,secret AS decrypted_secret FROM vault.secrets;
CREATE OR REPLACE FUNCTION vault.create_secret(new_secret text,new_name text DEFAULT NULL,new_description text DEFAULT '')
RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE v_id uuid;
BEGIN
  INSERT INTO vault.secrets(name,secret,description) VALUES(new_name,new_secret,new_description) RETURNING id INTO v_id;
  RETURN v_id;
END $$;

CREATE TABLE cron.job(jobid bigserial PRIMARY KEY,jobname text UNIQUE NOT NULL,schedule text NOT NULL,command text NOT NULL,active boolean NOT NULL DEFAULT true);
CREATE OR REPLACE FUNCTION cron.schedule(job_name text,schedule text,command text)
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE v_id bigint;
BEGIN
  INSERT INTO cron.job(jobname,schedule,command) VALUES(job_name,schedule,command)
  ON CONFLICT(jobname) DO UPDATE SET schedule=EXCLUDED.schedule,command=EXCLUDED.command,active=true
  RETURNING jobid INTO v_id;
  RETURN v_id;
END $$;

-- Simulate existing order-engine jobs and assert this migration does not alter them.
INSERT INTO cron.job(jobid,jobname,schedule,command,active)
OVERRIDING SYSTEM VALUE
VALUES (8,'digiarz-limit-orders','* * * * *','SELECT 8',true),
       (12,'digiarz-stop-limit-orders','* * * * *','SELECT 12',true);
INSERT INTO vault.secrets(name,secret,description)
VALUES ('digiarz_toman_project_url','https://example.supabase.co','test'),
       ('digiarz_toman_anon_key','test-anon-jwt','test');
