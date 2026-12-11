-- RECOVERED SOURCE ONLY — DO NOT PLACE IN supabase/migrations OR REPLAY.
-- Authoritative statement text copied read-only from public project gfoaubfilhttnwjykaox
-- supabase_migrations.schema_migrations version 20261113154750, name add_admin_role_probe.
-- Recovered 2026-12-01. This file is evidence for reconciliation, not deployment input.

create or replace function public.is_current_user_super_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (select auth.uid()) is not null and private.is_super_admin();
$$;
revoke all on function public.is_current_user_super_admin() from public, anon;
grant execute on function public.is_current_user_super_admin() to authenticated;
