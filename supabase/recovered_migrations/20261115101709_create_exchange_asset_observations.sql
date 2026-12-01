-- RECOVERED SOURCE ONLY — DO NOT PLACE IN supabase/migrations OR REPLAY.
-- Authoritative statement text copied read-only from public project gfoaubfilhttnwjykaox
-- supabase_migrations.schema_migrations version 20261115101709, name create_exchange_asset_observations.
-- Recovered 2026-12-01. This file is evidence for reconciliation, not deployment input.

create table if not exists public.exchange_asset_observations (
  id bigint generated always as identity primary key,
  exchange text not null check (exchange in ('nobitex','wallex','bitpin','ramzinex','tabdeal','ompfinex','exir','bit24','balinex','abantether','okex','tetherland','kifpool')),
  market_symbol text not null,
  base_symbol text,
  quote_symbol text,
  asset_name text,
  coingecko_id text references public.crypto_assets(coingecko_id) on update cascade on delete set null,
  match_status text not null default 'pending' check (match_status in ('pending','matched','ambiguous','unmatched')),
  source_url text not null,
  source_payload jsonb,
  is_active boolean not null default true,
  first_seen_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  unique(exchange, market_symbol)
);
create index if not exists exchange_asset_observations_symbol_idx
  on public.exchange_asset_observations (upper(base_symbol));
create index if not exists exchange_asset_observations_match_idx
  on public.exchange_asset_observations (match_status, last_seen_at desc);
alter table public.exchange_asset_observations enable row level security;
revoke all on public.exchange_asset_observations from anon, authenticated;
grant all on public.exchange_asset_observations to service_role;
comment on table public.exchange_asset_observations is 'Read-only exchange listing evidence. Never enables demo trading pairs; unmatched/ambiguous assets remain staged for review.';
