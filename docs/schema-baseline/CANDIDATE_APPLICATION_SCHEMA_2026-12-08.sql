-- GENERATED CANDIDATE ONLY — DO NOT EXECUTE AS-IS.
-- Read-only Supabase catalog snapshots dated 2026-12-08.
-- Excludes roles, grants, extensions, platform schemas/event triggers, data, migration history.
-- Review external dependencies (auth.users/auth.uid), SQL routine ordering, owners, security and policy intent.
-- Two-phase tables/constraints reduces intra-app FK ordering issues; it does not prove a valid restore order.
BEGIN;
CREATE SCHEMA IF NOT EXISTS public;
CREATE SCHEMA IF NOT EXISTS private;

-- private.admin_asset_refresh_limits; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."admin_asset_refresh_limits" (
  "coingecko_id" text NOT NULL,
  "last_requested_at" timestamp with time zone NOT NULL,
  "requested_by" uuid NOT NULL
);

-- private.admin_users; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."admin_users" (
  "user_id" uuid NOT NULL,
  "role" text NOT NULL,
  "granted_at" timestamp with time zone DEFAULT now() NOT NULL,
  "granted_by" uuid
);

-- private.admin_wallet_adjustments; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."admin_wallet_adjustments" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "admin_user_id" uuid NOT NULL,
  "target_user_id" uuid NOT NULL,
  "currency" text NOT NULL,
  "direction" text NOT NULL,
  "amount" numeric(30,10) NOT NULL,
  "balance_before" numeric(30,10) NOT NULL,
  "balance_after" numeric(30,10) NOT NULL,
  "reason" text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- private.crypto_assets_sync_requests; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."crypto_assets_sync_requests" (
  "request_id" bigint NOT NULL,
  "page_number" integer NOT NULL,
  "queued_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- private.crypto_assets_sync_state; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."crypto_assets_sync_state" (
  "singleton" boolean DEFAULT true NOT NULL,
  "next_page" integer DEFAULT 1 NOT NULL,
  "scan_complete" boolean DEFAULT false NOT NULL,
  "last_full_sync_at" timestamp with time zone,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- private.digiarz_pg_net_queue_backup_20261121; source owner=postgres; RLS=false; FORCE=false
CREATE TABLE "private"."digiarz_pg_net_queue_backup_20261121" (
  "captured_at" timestamp with time zone,
  "id" bigint,
  "method" net.http_method,
  "url" text,
  "headers" jsonb,
  "body" bytea,
  "timeout_milliseconds" integer
);

-- private.digiarz_pg_net_response_backup_20261121; source owner=postgres; RLS=false; FORCE=false
CREATE TABLE "private"."digiarz_pg_net_response_backup_20261121" (
  "captured_at" timestamp with time zone,
  "id" bigint,
  "status_code" integer,
  "content_type" text,
  "headers" jsonb,
  "content" text,
  "timed_out" boolean,
  "error_msg" text,
  "created" timestamp with time zone
);

-- private.market_fx_sync_requests; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."market_fx_sync_requests" (
  "request_id" bigint NOT NULL,
  "queued_at" timestamp with time zone DEFAULT now() NOT NULL,
  "processed_at" timestamp with time zone
);

-- private.market_fx_sync_state; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."market_fx_sync_state" (
  "id" boolean DEFAULT true NOT NULL,
  "last_requested_at" timestamp with time zone
);

-- private.market_pair_admin_audit; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."market_pair_admin_audit" (
  "id" bigint NOT NULL,
  "pair_symbol" text NOT NULL,
  "coingecko_id" text NOT NULL,
  "action" text NOT NULL,
  "admin_user_id" uuid,
  "reason" text,
  "validation_snapshot" jsonb DEFAULT '{}'::jsonb NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- private.market_price_refresh_control; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."market_price_refresh_control" (
  "id" boolean DEFAULT true NOT NULL,
  "last_requested_at" timestamp with time zone DEFAULT (now() - '01:00:00'::interval) NOT NULL
);

-- private.market_price_sync_requests; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."market_price_sync_requests" (
  "request_id" bigint NOT NULL,
  "queued_at" timestamp with time zone DEFAULT now() NOT NULL,
  "provider" text DEFAULT 'CoinGecko'::text NOT NULL
);

-- private.toman_refresh_scheduler_credentials; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "private"."toman_refresh_scheduler_credentials" (
  "singleton" boolean DEFAULT true NOT NULL,
  "token_sha256" bytea NOT NULL,
  "created_at" timestamp with time zone DEFAULT clock_timestamp() NOT NULL
);

-- public.admin_market_listings; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."admin_market_listings" (
  "coingecko_id" text NOT NULL,
  "added_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- public.asset_balances; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."asset_balances" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "user_id" uuid NOT NULL,
  "asset" text NOT NULL,
  "balance" numeric(28,8) DEFAULT 0 NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- public.bit24_exchange_sync_requests; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."bit24_exchange_sync_requests" (
  "request_id" bigint NOT NULL,
  "requested_at" timestamp with time zone DEFAULT now() NOT NULL,
  "processed_at" timestamp with time zone,
  "http_status" integer,
  "error_message" text
);

-- public.coin_review_reports; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."coin_review_reports" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "review_id" uuid NOT NULL,
  "reporter_user_id" uuid NOT NULL,
  "reason" text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- public.coin_reviews; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."coin_reviews" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "user_id" uuid NOT NULL,
  "symbol" text NOT NULL,
  "rating" smallint NOT NULL,
  "comment" text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- public.conditional_orders; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."conditional_orders" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "order_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "symbol" text NOT NULL,
  "side" text DEFAULT 'sell'::text NOT NULL,
  "order_kind" text NOT NULL,
  "trigger_price" numeric NOT NULL,
  "amount" numeric NOT NULL,
  "status" text DEFAULT 'pending'::text NOT NULL,
  "execution_order_id" uuid,
  "executed_price" numeric,
  "attempt_count" integer DEFAULT 0 NOT NULL,
  "last_error" text,
  "triggered_at" timestamp with time zone,
  "executed_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "limit_price" numeric
);

-- public.crypto_asset_catalog_state; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."crypto_asset_catalog_state" (
  "state_key" text NOT NULL,
  "next_page" integer DEFAULT 1 NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- public.crypto_assets; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."crypto_assets" (
  "coingecko_id" text NOT NULL,
  "symbol" text NOT NULL,
  "name" text NOT NULL,
  "image_url" text,
  "market_cap_rank" integer,
  "current_price_usd" numeric(30,12),
  "price_toman" numeric(30,2),
  "price_change_percentage_24h" numeric(20,8),
  "market_cap_usd" numeric(30,2),
  "total_volume_usd" numeric(30,2),
  "last_updated" timestamp with time zone,
  "is_active" boolean DEFAULT true NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- public.demo_trading_fees; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."demo_trading_fees" (
  "quote_asset" text NOT NULL,
  "maker_fee_rate" numeric(10,8) NOT NULL,
  "taker_fee_rate" numeric(10,8) NOT NULL,
  "is_enabled" boolean DEFAULT true NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- public.demo_trading_pairs; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."demo_trading_pairs" (
  "pair_symbol" text NOT NULL,
  "base_coingecko_id" text NOT NULL,
  "quote_asset" text DEFAULT 'USDT'::text NOT NULL,
  "is_enabled" boolean DEFAULT true NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- public.exchange_asset_observations; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."exchange_asset_observations" (
  "id" bigint NOT NULL,
  "exchange" text NOT NULL,
  "market_symbol" text NOT NULL,
  "base_symbol" text,
  "quote_symbol" text,
  "asset_name" text,
  "coingecko_id" text,
  "match_status" text DEFAULT 'pending'::text NOT NULL,
  "source_url" text NOT NULL,
  "source_payload" jsonb,
  "is_active" boolean DEFAULT true NOT NULL,
  "first_seen_at" timestamp with time zone DEFAULT now() NOT NULL,
  "last_seen_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- public.exchange_asset_sync_requests; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."exchange_asset_sync_requests" (
  "request_id" bigint NOT NULL,
  "exchange" text NOT NULL,
  "requested_at" timestamp with time zone DEFAULT now() NOT NULL,
  "processed_at" timestamp with time zone,
  "http_status" integer,
  "error_message" text
);

-- public.market_fx_rates; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."market_fx_rates" (
  "symbol" text NOT NULL,
  "price_toman" numeric NOT NULL,
  "source" text NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "source_updated_at" timestamp with time zone,
  "is_stale" boolean DEFAULT true NOT NULL
);

-- public.market_prices; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."market_prices" (
  "symbol" text NOT NULL,
  "price" numeric(38,18) NOT NULL,
  "source" text NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);

-- public.market_toman_price_history; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."market_toman_price_history" (
  "id" bigint NOT NULL,
  "exchange" text NOT NULL,
  "asset_symbol" text NOT NULL,
  "price_toman" numeric(40,22) NOT NULL,
  "bid_toman" numeric(40,22),
  "ask_toman" numeric(40,22),
  "change_24h_pct" numeric(18,8),
  "volume_24h_toman" numeric(38,8),
  "recorded_at" timestamp with time zone DEFAULT now() NOT NULL,
  "asset_name_fa" text,
  "asset_name_en" text
);

-- public.market_toman_prices; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."market_toman_prices" (
  "id" bigint NOT NULL,
  "exchange" text NOT NULL,
  "asset_symbol" text NOT NULL,
  "quote_currency" text DEFAULT 'TOMAN'::text NOT NULL,
  "price_toman" numeric(40,22) NOT NULL,
  "bid_toman" numeric(40,22),
  "ask_toman" numeric(40,22),
  "high_24h_toman" numeric(40,22),
  "low_24h_toman" numeric(40,22),
  "change_24h_pct" numeric(18,8),
  "volume_24h_toman" numeric(38,8),
  "fetched_at" timestamp with time zone DEFAULT now() NOT NULL,
  "asset_name_fa" text,
  "asset_name_en" text,
  "trade_status" text DEFAULT 'unknown'::text NOT NULL,
  "last_trade_at" timestamp with time zone,
  "quote_fetched_at" timestamp with time zone
);

-- public.order_reservations; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."order_reservations" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "order_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "asset" text NOT NULL,
  "reserved_amount" numeric NOT NULL,
  "released_amount" numeric DEFAULT 0 NOT NULL,
  "status" text DEFAULT 'reserved'::text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "consumed_amount" numeric DEFAULT 0 NOT NULL
);

-- public.orders; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."orders" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "user_id" uuid NOT NULL,
  "symbol" text NOT NULL,
  "side" text NOT NULL,
  "order_type" text DEFAULT 'market'::text NOT NULL,
  "amount" numeric(24,8) NOT NULL,
  "price" numeric(24,8),
  "status" text DEFAULT 'pending'::text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now(),
  "filled_amount" numeric DEFAULT 0 NOT NULL,
  "remaining_amount" numeric NOT NULL
);

-- public.profiles; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."profiles" (
  "id" uuid NOT NULL,
  "email" text,
  "created_at" timestamp with time zone DEFAULT now(),
  "is_active" boolean DEFAULT true NOT NULL,
  "deactivated_at" timestamp with time zone
);

-- public.toman_market_refresh_lease; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."toman_market_refresh_lease" (
  "singleton" boolean DEFAULT true NOT NULL,
  "lease_token" uuid NOT NULL,
  "lease_until" timestamp with time zone NOT NULL,
  "acquired_at" timestamp with time zone DEFAULT clock_timestamp() NOT NULL
);

-- public.trades; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."trades" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "user_id" uuid NOT NULL,
  "symbol" text NOT NULL,
  "side" text NOT NULL,
  "amount" numeric(24,8) NOT NULL,
  "price" numeric(24,8) NOT NULL,
  "created_at" timestamp with time zone DEFAULT now(),
  "order_id" uuid
);

-- public.transactions; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."transactions" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "user_id" uuid NOT NULL,
  "currency" text NOT NULL,
  "amount" numeric(24,8) NOT NULL,
  "transaction_type" text NOT NULL,
  "description" text,
  "created_at" timestamp with time zone DEFAULT now()
);

-- public.wallets; source owner=postgres; RLS=true; FORCE=false
CREATE TABLE "public"."wallets" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "user_id" uuid NOT NULL,
  "balance_usdt" numeric(24,8) DEFAULT 200 NOT NULL,
  "balance_irr" numeric(24,0) DEFAULT 500000000 NOT NULL,
  "created_at" timestamp with time zone DEFAULT now()
);

ALTER TABLE "private"."admin_asset_refresh_limits" ADD CONSTRAINT "admin_asset_refresh_limits_pkey" PRIMARY KEY (coingecko_id);

ALTER TABLE "private"."admin_users" ADD CONSTRAINT "admin_users_granted_by_fkey" FOREIGN KEY (granted_by) REFERENCES auth.users(id) ON DELETE RESTRICT;

ALTER TABLE "private"."admin_users" ADD CONSTRAINT "admin_users_pkey" PRIMARY KEY (user_id);

ALTER TABLE "private"."admin_users" ADD CONSTRAINT "admin_users_role_check" CHECK (role = 'super_admin'::text);

ALTER TABLE "private"."admin_users" ADD CONSTRAINT "admin_users_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE RESTRICT;

ALTER TABLE "private"."admin_wallet_adjustments" ADD CONSTRAINT "admin_wallet_adjustments_admin_user_id_fkey" FOREIGN KEY (admin_user_id) REFERENCES auth.users(id) ON DELETE RESTRICT;

ALTER TABLE "private"."admin_wallet_adjustments" ADD CONSTRAINT "admin_wallet_adjustments_amount_check" CHECK (amount > 0::numeric);

ALTER TABLE "private"."admin_wallet_adjustments" ADD CONSTRAINT "admin_wallet_adjustments_currency_check" CHECK (currency = ANY (ARRAY['USDT'::text, 'TOMAN'::text]));

ALTER TABLE "private"."admin_wallet_adjustments" ADD CONSTRAINT "admin_wallet_adjustments_direction_check" CHECK (direction = ANY (ARRAY['credit'::text, 'debit'::text]));

ALTER TABLE "private"."admin_wallet_adjustments" ADD CONSTRAINT "admin_wallet_adjustments_pkey" PRIMARY KEY (id);

ALTER TABLE "private"."admin_wallet_adjustments" ADD CONSTRAINT "admin_wallet_adjustments_reason_check" CHECK (char_length(reason) >= 5 AND char_length(reason) <= 500);

ALTER TABLE "private"."admin_wallet_adjustments" ADD CONSTRAINT "admin_wallet_adjustments_target_user_id_fkey" FOREIGN KEY (target_user_id) REFERENCES auth.users(id) ON DELETE RESTRICT;

ALTER TABLE "private"."crypto_assets_sync_requests" ADD CONSTRAINT "crypto_assets_sync_requests_page_number_check" CHECK (page_number > 0);

ALTER TABLE "private"."crypto_assets_sync_requests" ADD CONSTRAINT "crypto_assets_sync_requests_pkey" PRIMARY KEY (request_id);

ALTER TABLE "private"."crypto_assets_sync_state" ADD CONSTRAINT "crypto_assets_sync_state_pkey" PRIMARY KEY (singleton);

ALTER TABLE "private"."crypto_assets_sync_state" ADD CONSTRAINT "crypto_assets_sync_state_singleton_check" CHECK (singleton);

ALTER TABLE "private"."market_fx_sync_requests" ADD CONSTRAINT "market_fx_sync_requests_pkey" PRIMARY KEY (request_id);

ALTER TABLE "private"."market_fx_sync_state" ADD CONSTRAINT "market_fx_sync_state_id_check" CHECK (id = true);

ALTER TABLE "private"."market_fx_sync_state" ADD CONSTRAINT "market_fx_sync_state_pkey" PRIMARY KEY (id);

ALTER TABLE "private"."market_pair_admin_audit" ADD CONSTRAINT "market_pair_admin_audit_action_check" CHECK (action = ANY (ARRAY['enabled'::text, 'disabled'::text]));

ALTER TABLE "private"."market_pair_admin_audit" ADD CONSTRAINT "market_pair_admin_audit_admin_user_id_fkey" FOREIGN KEY (admin_user_id) REFERENCES auth.users(id) ON DELETE SET NULL;

ALTER TABLE "private"."market_pair_admin_audit" ADD CONSTRAINT "market_pair_admin_audit_pkey" PRIMARY KEY (id);

ALTER TABLE "private"."market_price_refresh_control" ADD CONSTRAINT "market_price_refresh_control_id_check" CHECK (id IS TRUE);

ALTER TABLE "private"."market_price_refresh_control" ADD CONSTRAINT "market_price_refresh_control_pkey" PRIMARY KEY (id);

ALTER TABLE "private"."market_price_sync_requests" ADD CONSTRAINT "market_price_sync_requests_pkey" PRIMARY KEY (request_id);

ALTER TABLE "private"."toman_refresh_scheduler_credentials" ADD CONSTRAINT "toman_refresh_scheduler_credentials_pkey" PRIMARY KEY (singleton);

ALTER TABLE "private"."toman_refresh_scheduler_credentials" ADD CONSTRAINT "toman_refresh_scheduler_credentials_singleton_check" CHECK (singleton);

ALTER TABLE "public"."admin_market_listings" ADD CONSTRAINT "admin_market_listings_added_by_fkey" FOREIGN KEY (added_by) REFERENCES auth.users(id) ON DELETE SET NULL;

ALTER TABLE "public"."admin_market_listings" ADD CONSTRAINT "admin_market_listings_coingecko_id_fkey" FOREIGN KEY (coingecko_id) REFERENCES crypto_assets(coingecko_id) ON DELETE RESTRICT;

ALTER TABLE "public"."admin_market_listings" ADD CONSTRAINT "admin_market_listings_pkey" PRIMARY KEY (coingecko_id);

ALTER TABLE "public"."asset_balances" ADD CONSTRAINT "asset_balances_asset_upper" CHECK (asset = upper(asset));

ALTER TABLE "public"."asset_balances" ADD CONSTRAINT "asset_balances_nonnegative" CHECK (balance >= 0::numeric);

ALTER TABLE "public"."asset_balances" ADD CONSTRAINT "asset_balances_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."asset_balances" ADD CONSTRAINT "asset_balances_user_asset_unique" UNIQUE (user_id, asset);

ALTER TABLE "public"."asset_balances" ADD CONSTRAINT "asset_balances_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."bit24_exchange_sync_requests" ADD CONSTRAINT "bit24_exchange_sync_requests_pkey" PRIMARY KEY (request_id);

ALTER TABLE "public"."coin_review_reports" ADD CONSTRAINT "coin_review_reports_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."coin_review_reports" ADD CONSTRAINT "coin_review_reports_reason_check" CHECK (char_length(btrim(reason)) >= 5 AND char_length(btrim(reason)) <= 500);

ALTER TABLE "public"."coin_review_reports" ADD CONSTRAINT "coin_review_reports_reporter_user_id_fkey" FOREIGN KEY (reporter_user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."coin_review_reports" ADD CONSTRAINT "coin_review_reports_review_id_fkey" FOREIGN KEY (review_id) REFERENCES coin_reviews(id) ON DELETE CASCADE;

ALTER TABLE "public"."coin_review_reports" ADD CONSTRAINT "coin_review_reports_review_id_reporter_user_id_key" UNIQUE (review_id, reporter_user_id);

ALTER TABLE "public"."coin_reviews" ADD CONSTRAINT "coin_reviews_comment_check" CHECK (char_length(btrim(comment)) >= 5 AND char_length(btrim(comment)) <= 1000);

ALTER TABLE "public"."coin_reviews" ADD CONSTRAINT "coin_reviews_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."coin_reviews" ADD CONSTRAINT "coin_reviews_rating_check" CHECK (rating >= 1 AND rating <= 5);

ALTER TABLE "public"."coin_reviews" ADD CONSTRAINT "coin_reviews_symbol_check" CHECK (symbol ~ '^[A-Z0-9]{2,20}$'::text);

ALTER TABLE "public"."coin_reviews" ADD CONSTRAINT "coin_reviews_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."coin_reviews" ADD CONSTRAINT "coin_reviews_user_id_symbol_key" UNIQUE (user_id, symbol);

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_amount_check" CHECK (amount > 0::numeric);

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_attempt_count_check" CHECK (attempt_count >= 0);

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_executed_price_check" CHECK (executed_price IS NULL OR executed_price > 0::numeric);

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_execution_order_id_fkey" FOREIGN KEY (execution_order_id) REFERENCES orders(id) ON DELETE SET NULL;

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_order_id_fkey" FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE;

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_order_id_key" UNIQUE (order_id);

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_order_kind_check" CHECK (order_kind = ANY (ARRAY['take_profit'::text, 'stop_loss'::text, 'stop_limit'::text]));

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_side_check" CHECK (side = ANY (ARRAY['buy'::text, 'sell'::text]));

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'triggered'::text, 'filled'::text, 'cancelled'::text, 'rejected'::text]));

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_stop_limit_fields_chk" CHECK (order_kind = 'stop_limit'::text AND limit_price IS NOT NULL AND limit_price > 0::numeric OR (order_kind = ANY (ARRAY['take_profit'::text, 'stop_loss'::text])) AND limit_price IS NULL);

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_symbol_check" CHECK (symbol ~ '^[A-Z0-9]{2,15}USDT$'::text);

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_trigger_price_check" CHECK (trigger_price > 0::numeric);

ALTER TABLE "public"."conditional_orders" ADD CONSTRAINT "conditional_orders_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."crypto_asset_catalog_state" ADD CONSTRAINT "crypto_asset_catalog_state_next_page_check" CHECK (next_page >= 1 AND next_page <= 40);

ALTER TABLE "public"."crypto_asset_catalog_state" ADD CONSTRAINT "crypto_asset_catalog_state_pkey" PRIMARY KEY (state_key);

ALTER TABLE "public"."crypto_assets" ADD CONSTRAINT "crypto_assets_pkey" PRIMARY KEY (coingecko_id);

ALTER TABLE "public"."demo_trading_fees" ADD CONSTRAINT "demo_trading_fees_maker_fee_rate_check" CHECK (maker_fee_rate >= 0::numeric AND maker_fee_rate <= 0.05);

ALTER TABLE "public"."demo_trading_fees" ADD CONSTRAINT "demo_trading_fees_pkey" PRIMARY KEY (quote_asset);

ALTER TABLE "public"."demo_trading_fees" ADD CONSTRAINT "demo_trading_fees_quote_asset_check" CHECK (quote_asset ~ '^[A-Z0-9]{2,12}$'::text);

ALTER TABLE "public"."demo_trading_fees" ADD CONSTRAINT "demo_trading_fees_taker_fee_rate_check" CHECK (taker_fee_rate >= 0::numeric AND taker_fee_rate <= 0.05);

ALTER TABLE "public"."demo_trading_pairs" ADD CONSTRAINT "demo_trading_pairs_base_coingecko_id_fkey" FOREIGN KEY (base_coingecko_id) REFERENCES crypto_assets(coingecko_id);

ALTER TABLE "public"."demo_trading_pairs" ADD CONSTRAINT "demo_trading_pairs_pkey" PRIMARY KEY (pair_symbol);

ALTER TABLE "public"."demo_trading_pairs" ADD CONSTRAINT "demo_trading_pairs_quote_check" CHECK (quote_asset = 'USDT'::text);

ALTER TABLE "public"."demo_trading_pairs" ADD CONSTRAINT "demo_trading_pairs_symbol_format" CHECK (pair_symbol ~ '^[A-Z0-9]{2,15}USDT$'::text);

ALTER TABLE "public"."demo_trading_pairs" ADD CONSTRAINT "demo_trading_pairs_unique_base" UNIQUE (base_coingecko_id);

ALTER TABLE "public"."exchange_asset_observations" ADD CONSTRAINT "exchange_asset_observations_coingecko_id_fkey" FOREIGN KEY (coingecko_id) REFERENCES crypto_assets(coingecko_id) ON UPDATE CASCADE ON DELETE SET NULL;

ALTER TABLE "public"."exchange_asset_observations" ADD CONSTRAINT "exchange_asset_observations_exchange_check" CHECK (exchange = ANY (ARRAY['nobitex'::text, 'wallex'::text, 'bitpin'::text, 'ramzinex'::text, 'tabdeal'::text, 'ompfinex'::text, 'exir'::text, 'bit24'::text, 'balinex'::text, 'abantether'::text, 'okex'::text, 'tetherland'::text, 'kifpool'::text]));

ALTER TABLE "public"."exchange_asset_observations" ADD CONSTRAINT "exchange_asset_observations_exchange_market_symbol_key" UNIQUE (exchange, market_symbol);

ALTER TABLE "public"."exchange_asset_observations" ADD CONSTRAINT "exchange_asset_observations_match_status_check" CHECK (match_status = ANY (ARRAY['pending'::text, 'matched'::text, 'ambiguous'::text, 'unmatched'::text]));

ALTER TABLE "public"."exchange_asset_observations" ADD CONSTRAINT "exchange_asset_observations_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."exchange_asset_sync_requests" ADD CONSTRAINT "exchange_asset_sync_requests_exchange_check" CHECK (exchange = ANY (ARRAY['nobitex'::text, 'wallex'::text, 'tabdeal'::text, 'ompfinex'::text, 'exir'::text, 'abantether'::text, 'kifpool'::text]));

ALTER TABLE "public"."exchange_asset_sync_requests" ADD CONSTRAINT "exchange_asset_sync_requests_pkey" PRIMARY KEY (request_id);

ALTER TABLE "public"."market_fx_rates" ADD CONSTRAINT "market_fx_rates_pkey" PRIMARY KEY (symbol);

ALTER TABLE "public"."market_fx_rates" ADD CONSTRAINT "market_fx_rates_price_toman_check" CHECK (price_toman > 0::numeric);

ALTER TABLE "public"."market_prices" ADD CONSTRAINT "market_prices_pkey" PRIMARY KEY (symbol);

ALTER TABLE "public"."market_prices" ADD CONSTRAINT "market_prices_price_check" CHECK (price > 0::numeric);

ALTER TABLE "public"."market_toman_price_history" ADD CONSTRAINT "market_toman_price_history_asset_symbol_check" CHECK (asset_symbol ~ '^[A-Z0-9]{2,20}$'::text);

ALTER TABLE "public"."market_toman_price_history" ADD CONSTRAINT "market_toman_price_history_exchange_check" CHECK (exchange = ANY (ARRAY['nobitex'::text, 'wallex'::text, 'bit24'::text, 'kifpool'::text, 'iran_market'::text, 'bitpin'::text, 'ramzinex'::text, 'tabdeal'::text, 'ompfinex'::text, 'exir'::text, 'balinex'::text, 'abantether'::text, 'okex'::text, 'tetherland'::text]));

ALTER TABLE "public"."market_toman_price_history" ADD CONSTRAINT "market_toman_price_history_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."market_toman_price_history" ADD CONSTRAINT "market_toman_price_history_price_toman_check" CHECK (price_toman > 0::numeric);

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_ask_toman_check" CHECK (ask_toman IS NULL OR ask_toman > 0::numeric);

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_asset_symbol_check" CHECK (asset_symbol ~ '^[A-Z0-9]{2,20}$'::text);

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_bid_toman_check" CHECK (bid_toman IS NULL OR bid_toman > 0::numeric);

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_exchange_asset_symbol_quote_currency_key" UNIQUE (exchange, asset_symbol, quote_currency);

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_exchange_check" CHECK (exchange = ANY (ARRAY['nobitex'::text, 'wallex'::text, 'bit24'::text, 'kifpool'::text, 'iran_market'::text, 'bitpin'::text, 'ramzinex'::text, 'tabdeal'::text, 'ompfinex'::text, 'exir'::text, 'balinex'::text, 'abantether'::text, 'okex'::text, 'tetherland'::text]));

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_high_24h_toman_check" CHECK (high_24h_toman IS NULL OR high_24h_toman > 0::numeric);

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_low_24h_toman_check" CHECK (low_24h_toman IS NULL OR low_24h_toman > 0::numeric);

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_price_toman_check" CHECK (price_toman > 0::numeric);

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_quote_currency_check" CHECK (quote_currency = 'TOMAN'::text);

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_trade_status_check" CHECK (trade_status = ANY (ARRAY['last_trade_available'::text, 'no_recent_trade'::text, 'unknown'::text])) NOT VALID;

ALTER TABLE "public"."market_toman_prices" ADD CONSTRAINT "market_toman_prices_volume_24h_toman_check" CHECK (volume_24h_toman IS NULL OR volume_24h_toman >= 0::numeric);

ALTER TABLE "public"."order_reservations" ADD CONSTRAINT "order_reservations_accounting_check" CHECK (consumed_amount >= 0::numeric AND (consumed_amount + released_amount) <= reserved_amount);

ALTER TABLE "public"."order_reservations" ADD CONSTRAINT "order_reservations_amount_check" CHECK (released_amount <= reserved_amount);

ALTER TABLE "public"."order_reservations" ADD CONSTRAINT "order_reservations_order_user_fk" FOREIGN KEY (order_id, user_id) REFERENCES orders(id, user_id) ON DELETE CASCADE;

ALTER TABLE "public"."order_reservations" ADD CONSTRAINT "order_reservations_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."order_reservations" ADD CONSTRAINT "order_reservations_released_amount_check" CHECK (released_amount >= 0::numeric);

ALTER TABLE "public"."order_reservations" ADD CONSTRAINT "order_reservations_reserved_amount_check" CHECK (reserved_amount > 0::numeric);

ALTER TABLE "public"."order_reservations" ADD CONSTRAINT "order_reservations_status_check" CHECK (status = ANY (ARRAY['reserved'::text, 'released'::text, 'consumed'::text]));

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_amount_accounting_chk" CHECK ((filled_amount + remaining_amount) = amount);

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_amount_positive" CHECK (amount > 0::numeric);

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_filled_amount_range_chk" CHECK (filled_amount >= 0::numeric AND filled_amount <= amount);

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_id_user_id_unique" UNIQUE (id, user_id);

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_limit_price_required_chk" CHECK (order_type <> 'limit'::text OR price IS NOT NULL);

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_price_positive" CHECK (price IS NULL OR price > 0::numeric);

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_remaining_amount_range_chk" CHECK (remaining_amount >= 0::numeric AND remaining_amount <= amount);

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_side_check" CHECK (side = ANY (ARRAY['buy'::text, 'sell'::text]));

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_status_valid" CHECK (status = ANY (ARRAY['pending'::text, 'partially_filled'::text, 'triggered'::text, 'filled'::text, 'cancelled'::text, 'rejected'::text]));

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_type_valid" CHECK (order_type = ANY (ARRAY['market'::text, 'limit'::text, 'conditional'::text]));

ALTER TABLE "public"."orders" ADD CONSTRAINT "orders_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."profiles" ADD CONSTRAINT "profiles_id_fkey" FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."profiles" ADD CONSTRAINT "profiles_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."toman_market_refresh_lease" ADD CONSTRAINT "toman_market_refresh_lease_pkey" PRIMARY KEY (singleton);

ALTER TABLE "public"."toman_market_refresh_lease" ADD CONSTRAINT "toman_market_refresh_lease_singleton_check" CHECK (singleton);

ALTER TABLE "public"."trades" ADD CONSTRAINT "trades_amount_positive" CHECK (amount > 0::numeric);

ALTER TABLE "public"."trades" ADD CONSTRAINT "trades_order_id_fk" FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE SET NULL;

ALTER TABLE "public"."trades" ADD CONSTRAINT "trades_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."trades" ADD CONSTRAINT "trades_price_positive" CHECK (price > 0::numeric);

ALTER TABLE "public"."trades" ADD CONSTRAINT "trades_side_valid" CHECK (side = ANY (ARRAY['buy'::text, 'sell'::text]));

ALTER TABLE "public"."trades" ADD CONSTRAINT "trades_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."transactions" ADD CONSTRAINT "transactions_amount_nonzero" CHECK (amount <> 0::numeric);

ALTER TABLE "public"."transactions" ADD CONSTRAINT "transactions_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."transactions" ADD CONSTRAINT "transactions_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."wallets" ADD CONSTRAINT "wallets_nonnegative_balance" CHECK (balance_usdt >= 0::numeric AND balance_irr >= 0::numeric);

ALTER TABLE "public"."wallets" ADD CONSTRAINT "wallets_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."wallets" ADD CONSTRAINT "wallets_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."wallets" ADD CONSTRAINT "wallets_user_id_key" UNIQUE (user_id);

CREATE UNIQUE INDEX admin_asset_refresh_limits_pkey ON private.admin_asset_refresh_limits USING btree (coingecko_id);

CREATE UNIQUE INDEX admin_users_pkey ON private.admin_users USING btree (user_id);

CREATE UNIQUE INDEX admin_wallet_adjustments_pkey ON private.admin_wallet_adjustments USING btree (id);

CREATE UNIQUE INDEX crypto_assets_sync_requests_pkey ON private.crypto_assets_sync_requests USING btree (request_id);

CREATE INDEX crypto_assets_sync_queued_at_idx ON private.crypto_assets_sync_requests USING btree (queued_at);

CREATE UNIQUE INDEX crypto_assets_sync_state_pkey ON private.crypto_assets_sync_state USING btree (singleton);

CREATE UNIQUE INDEX market_fx_sync_requests_pkey ON private.market_fx_sync_requests USING btree (request_id);

CREATE UNIQUE INDEX market_fx_sync_state_pkey ON private.market_fx_sync_state USING btree (id);

CREATE UNIQUE INDEX market_pair_admin_audit_pkey ON private.market_pair_admin_audit USING btree (id);

CREATE INDEX market_pair_admin_audit_pair_created_idx ON private.market_pair_admin_audit USING btree (pair_symbol, created_at DESC);

CREATE INDEX market_pair_admin_audit_admin_user_idx ON private.market_pair_admin_audit USING btree (admin_user_id) WHERE (admin_user_id IS NOT NULL);

CREATE UNIQUE INDEX market_price_refresh_control_pkey ON private.market_price_refresh_control USING btree (id);

CREATE UNIQUE INDEX market_price_sync_requests_pkey ON private.market_price_sync_requests USING btree (request_id);

CREATE UNIQUE INDEX toman_refresh_scheduler_credentials_pkey ON private.toman_refresh_scheduler_credentials USING btree (singleton);

CREATE UNIQUE INDEX admin_market_listings_pkey ON public.admin_market_listings USING btree (coingecko_id);

CREATE INDEX admin_market_listings_added_by_idx ON public.admin_market_listings USING btree (added_by) WHERE (added_by IS NOT NULL);

CREATE UNIQUE INDEX asset_balances_pkey ON public.asset_balances USING btree (id);

CREATE UNIQUE INDEX asset_balances_user_asset_unique ON public.asset_balances USING btree (user_id, asset);

CREATE UNIQUE INDEX bit24_exchange_sync_requests_pkey ON public.bit24_exchange_sync_requests USING btree (request_id);

CREATE UNIQUE INDEX coin_review_reports_pkey ON public.coin_review_reports USING btree (id);

CREATE UNIQUE INDEX coin_review_reports_review_id_reporter_user_id_key ON public.coin_review_reports USING btree (review_id, reporter_user_id);

CREATE UNIQUE INDEX coin_reviews_pkey ON public.coin_reviews USING btree (id);

CREATE UNIQUE INDEX coin_reviews_user_id_symbol_key ON public.coin_reviews USING btree (user_id, symbol);

CREATE INDEX coin_reviews_symbol_created_idx ON public.coin_reviews USING btree (symbol, created_at DESC);

CREATE UNIQUE INDEX conditional_orders_pkey ON public.conditional_orders USING btree (id);

CREATE UNIQUE INDEX conditional_orders_order_id_key ON public.conditional_orders USING btree (order_id);

CREATE INDEX conditional_orders_user_status_created_idx ON public.conditional_orders USING btree (user_id, status, created_at DESC);

CREATE INDEX conditional_orders_pending_created_idx ON public.conditional_orders USING btree (created_at) WHERE (status = 'pending'::text);

CREATE INDEX conditional_orders_execution_order_id_idx ON public.conditional_orders USING btree (execution_order_id);

CREATE INDEX conditional_orders_stop_limit_pending_idx ON public.conditional_orders USING btree (created_at) WHERE ((order_kind = 'stop_limit'::text) AND (status = 'pending'::text));

CREATE UNIQUE INDEX crypto_asset_catalog_state_pkey ON public.crypto_asset_catalog_state USING btree (state_key);

CREATE UNIQUE INDEX crypto_assets_pkey ON public.crypto_assets USING btree (coingecko_id);

CREATE INDEX crypto_assets_rank_idx ON public.crypto_assets USING btree (market_cap_rank);

CREATE INDEX crypto_assets_symbol_idx ON public.crypto_assets USING btree (lower(symbol));

CREATE INDEX crypto_assets_name_idx ON public.crypto_assets USING btree (lower(name));

CREATE INDEX crypto_assets_market_cap_idx ON public.crypto_assets USING btree (market_cap_usd DESC);

CREATE INDEX crypto_assets_upper_symbol_active_idx ON public.crypto_assets USING btree (upper(symbol)) WHERE (is_active IS TRUE);

CREATE UNIQUE INDEX demo_trading_fees_pkey ON public.demo_trading_fees USING btree (quote_asset);

CREATE UNIQUE INDEX demo_trading_pairs_pkey ON public.demo_trading_pairs USING btree (pair_symbol);

CREATE UNIQUE INDEX demo_trading_pairs_unique_base ON public.demo_trading_pairs USING btree (base_coingecko_id);

CREATE UNIQUE INDEX exchange_asset_observations_pkey ON public.exchange_asset_observations USING btree (id);

CREATE UNIQUE INDEX exchange_asset_observations_exchange_market_symbol_key ON public.exchange_asset_observations USING btree (exchange, market_symbol);

CREATE INDEX exchange_asset_observations_symbol_idx ON public.exchange_asset_observations USING btree (upper(base_symbol));

CREATE INDEX exchange_asset_observations_match_idx ON public.exchange_asset_observations USING btree (match_status, last_seen_at DESC);

CREATE UNIQUE INDEX exchange_asset_sync_requests_pkey ON public.exchange_asset_sync_requests USING btree (request_id);

CREATE UNIQUE INDEX market_fx_rates_pkey ON public.market_fx_rates USING btree (symbol);

CREATE UNIQUE INDEX market_prices_pkey ON public.market_prices USING btree (symbol);

CREATE UNIQUE INDEX market_toman_price_history_pkey ON public.market_toman_price_history USING btree (id);

CREATE INDEX market_toman_history_lookup_idx ON public.market_toman_price_history USING btree (exchange, asset_symbol, recorded_at DESC);

CREATE UNIQUE INDEX market_toman_prices_pkey ON public.market_toman_prices USING btree (id);

CREATE UNIQUE INDEX market_toman_prices_exchange_asset_symbol_quote_currency_key ON public.market_toman_prices USING btree (exchange, asset_symbol, quote_currency);

CREATE INDEX market_toman_prices_symbol_idx ON public.market_toman_prices USING btree (asset_symbol, fetched_at DESC);

CREATE INDEX market_toman_prices_fetched_idx ON public.market_toman_prices USING btree (fetched_at DESC);

CREATE UNIQUE INDEX order_reservations_pkey ON public.order_reservations USING btree (id);

CREATE UNIQUE INDEX order_reservations_order_unique ON public.order_reservations USING btree (order_id);

CREATE INDEX order_reservations_user_status_idx ON public.order_reservations USING btree (user_id, status);

CREATE UNIQUE INDEX orders_pkey ON public.orders USING btree (id);

CREATE UNIQUE INDEX orders_id_user_id_unique ON public.orders USING btree (id, user_id);

CREATE INDEX orders_limit_active_created_at_idx ON public.orders USING btree (created_at) WHERE ((order_type = 'limit'::text) AND (status = ANY (ARRAY['pending'::text, 'partially_filled'::text])));

CREATE UNIQUE INDEX profiles_pkey ON public.profiles USING btree (id);

CREATE UNIQUE INDEX toman_market_refresh_lease_pkey ON public.toman_market_refresh_lease USING btree (singleton);

CREATE UNIQUE INDEX trades_pkey ON public.trades USING btree (id);

CREATE INDEX trades_order_id_created_at_idx ON public.trades USING btree (order_id, created_at);

CREATE UNIQUE INDEX transactions_pkey ON public.transactions USING btree (id);

CREATE UNIQUE INDEX wallets_pkey ON public.wallets USING btree (id);

CREATE UNIQUE INDEX wallets_user_id_key ON public.wallets USING btree (user_id);

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.new_user_setup()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
    BEGIN
        INSERT INTO public.profiles (id, email)
        VALUES (NEW.id, NEW.email);

        INSERT INTO public.wallets (user_id, balance_usdt, balance_irr)
        VALUES (NEW.id, 200, 500000000);

        RETURN NEW;
    END;
    $function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.refresh_crypto_assets()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    r RECORD;
    v_page INTEGER;
    v_request_id BIGINT;
    v_payload JSONB;
    v_usd_irt NUMERIC;
    v_array_count INTEGER;
    v_pending BOOLEAN := FALSE;
    v_retry_page INTEGER := NULL;
    v_next_page INTEGER;
    v_scan_complete BOOLEAN;
    v_last_sync TIMESTAMPTZ;
BEGIN
    PERFORM pg_catalog.pg_advisory_xact_lock(20261108, 500);

    SELECT price_toman
    INTO v_usd_irt
    FROM public.market_fx_rates
    WHERE symbol = 'USD_IRT'
      AND is_stale = FALSE
      AND updated_at >= NOW() - INTERVAL '30 minutes'
    LIMIT 1;

    FOR r IN
        SELECT
            q.request_id,
            q.page_number,
            h.status_code,
            h.content,
            h.timed_out,
            h.error_msg
        FROM private.crypto_assets_sync_requests q
        LEFT JOIN net._http_response h
            ON h.id = q.request_id
        ORDER BY q.page_number
    LOOP
        IF r.status_code IS NULL THEN
            v_pending := TRUE;
            CONTINUE;
        END IF;

        IF r.status_code = 200
           AND COALESCE(r.timed_out, FALSE) = FALSE
           AND r.content IS NOT NULL THEN

            BEGIN
                v_payload := r.content::JSONB;

                IF pg_catalog.jsonb_typeof(v_payload) <> 'array' THEN
                    RAISE EXCEPTION 'Invalid CoinGecko response';
                END IF;

                v_array_count :=
                    pg_catalog.jsonb_array_length(v_payload);

                INSERT INTO public.crypto_assets (
                    coingecko_id,
                    symbol,
                    name,
                    image_url,
                    market_cap_rank,
                    current_price_usd,
                    price_toman,
                    price_change_percentage_24h,
                    market_cap_usd,
                    total_volume_usd,
                    last_updated,
                    is_active,
                    updated_at
                )
                SELECT
                    x.item ->> 'id',
                    UPPER(x.item ->> 'symbol'),
                    x.item ->> 'name',
                    x.item ->> 'image',

                    CASE
                        WHEN x.item ->> 'market_cap_rank'
                             ~ '^[0-9]+$'
                        THEN (x.item ->> 'market_cap_rank')::INTEGER
                    END,

                    CASE
                        WHEN x.item ->> 'current_price'
                             ~ '^[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$'
                        THEN (x.item ->> 'current_price')::NUMERIC
                    END,

                    CASE
                        WHEN v_usd_irt IS NOT NULL
                         AND x.item ->> 'current_price'
                             ~ '^[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$'
                        THEN ROUND(
                            (x.item ->> 'current_price')::NUMERIC
                            * v_usd_irt,
                            2
                        )
                    END,

                    CASE
                        WHEN x.item ->> 'price_change_percentage_24h'
                             ~ '^-?[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$'
                        THEN (x.item ->> 'price_change_percentage_24h')::NUMERIC
                    END,

                    CASE
                        WHEN x.item ->> 'market_cap'
                             ~ '^[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$'
                        THEN (x.item ->> 'market_cap')::NUMERIC
                    END,

                    CASE
                        WHEN x.item ->> 'total_volume'
                             ~ '^[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$'
                        THEN (x.item ->> 'total_volume')::NUMERIC
                    END,

                    NULLIF(x.item ->> 'last_updated', '')::TIMESTAMPTZ,
                    TRUE,
                    NOW()

                FROM pg_catalog.jsonb_array_elements(v_payload)
                    AS x(item)

                WHERE NULLIF(x.item ->> 'id', '') IS NOT NULL
                  AND NULLIF(x.item ->> 'symbol', '') IS NOT NULL
                  AND NULLIF(x.item ->> 'name', '') IS NOT NULL
                  AND x.item ->> 'current_price'
                      ~ '^[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?$'
                  AND (x.item ->> 'current_price')::NUMERIC > 0

                ON CONFLICT (coingecko_id)
                DO UPDATE SET
                    symbol = EXCLUDED.symbol,
                    name = EXCLUDED.name,
                    image_url = EXCLUDED.image_url,
                    market_cap_rank = EXCLUDED.market_cap_rank,
                    current_price_usd = EXCLUDED.current_price_usd,
                    price_toman = COALESCE(
                        EXCLUDED.price_toman,
                        public.crypto_assets.price_toman
                    ),
                    price_change_percentage_24h =
                        EXCLUDED.price_change_percentage_24h,
                    market_cap_usd = EXCLUDED.market_cap_usd,
                    total_volume_usd = EXCLUDED.total_volume_usd,
                    last_updated = EXCLUDED.last_updated,
                    is_active = TRUE,
                    updated_at = NOW();

                IF v_array_count < 250 THEN
                    UPDATE private.crypto_assets_sync_state
                    SET
                        scan_complete = TRUE,
                        last_full_sync_at = NOW(),
                        updated_at = NOW()
                    WHERE singleton = TRUE;
                ELSE
                    UPDATE private.crypto_assets_sync_state
                    SET
                        next_page = GREATEST(
                            next_page,
                            r.page_number + 1
                        ),
                        scan_complete = FALSE,
                        updated_at = NOW()
                    WHERE singleton = TRUE;
                END IF;

            EXCEPTION WHEN OTHERS THEN
                RAISE WARNING
                    'Page % processing failed: %',
                    r.page_number,
                    SQLERRM;

                v_retry_page := LEAST(
                    COALESCE(v_retry_page, r.page_number),
                    r.page_number
                );
            END;

        ELSE
            RAISE WARNING
                'Page % HTTP error: %, %',
                r.page_number,
                r.status_code,
                r.error_msg;

            v_retry_page := LEAST(
                COALESCE(v_retry_page, r.page_number),
                r.page_number
            );
        END IF;

        DELETE FROM private.crypto_assets_sync_requests
        WHERE request_id = r.request_id;
    END LOOP;

    IF v_retry_page IS NOT NULL THEN
        UPDATE private.crypto_assets_sync_state
        SET
            next_page = v_retry_page,
            scan_complete = FALSE,
            updated_at = NOW()
        WHERE singleton = TRUE;
    END IF;

    IF NOT v_pending
       AND NOT EXISTS (
           SELECT 1
           FROM private.crypto_assets_sync_requests
       ) THEN

        SELECT
            next_page,
            scan_complete,
            last_full_sync_at
        INTO
            v_next_page,
            v_scan_complete,
            v_last_sync
        FROM private.crypto_assets_sync_state
        WHERE singleton = TRUE;

        IF v_scan_complete
           AND (
               v_last_sync IS NULL
               OR v_last_sync < NOW() - INTERVAL '1 day'
           ) THEN

            UPDATE private.crypto_assets_sync_state
            SET
                next_page = 1,
                scan_complete = FALSE,
                updated_at = NOW()
            WHERE singleton = TRUE;

            v_next_page := 1;
            v_scan_complete := FALSE;
        END IF;

        IF NOT v_scan_complete THEN
            v_request_id := net.http_get(
                url :=
                    'https://api.coingecko.com/api/v3/coins/markets'
                    || '?vs_currency=usd'
                    || '&order=market_cap_desc'
                    || '&per_page=250'
                    || '&page=' || v_next_page::TEXT
                    || '&sparkline=false'
                    || '&price_change_percentage=24h',
                timeout_milliseconds := 20000
            );

            INSERT INTO private.crypto_assets_sync_requests (
                request_id,
                page_number
            )
            VALUES (
                v_request_id,
                v_next_page
            )
            ON CONFLICT (request_id) DO NOTHING;
        END IF;
    END IF;
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.refresh_crypto_assets_toman()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
    UPDATE public.crypto_assets AS ca
    SET price_toman = ROUND(
        ca.current_price_usd * fx.price_toman,
        2
    )
    FROM public.market_fx_rates AS fx
    WHERE fx.symbol = 'USD_IRT'
      AND fx.is_stale = FALSE
      AND fx.updated_at >= NOW() - INTERVAL '30 minutes'
      AND ca.current_price_usd IS NOT NULL
      AND ca.price_toman IS DISTINCT FROM ROUND(
          ca.current_price_usd * fx.price_toman,
          2
      );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=false
CREATE OR REPLACE FUNCTION public.admin_list_users()
 RETURNS TABLE(user_id uuid, email text, is_active boolean, created_at timestamp with time zone, balance_usdt numeric, balance_irr numeric)
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$ select * from private.admin_list_users(); $function$;

-- source owner: postgres; SECURITY DEFINER=false
CREATE OR REPLACE FUNCTION public.get_crypto_assets(p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_sort text DEFAULT 'rank'::text)
 RETURNS TABLE(coingecko_id text, symbol text, name text, image_url text, market_cap_rank integer, current_price_usd numeric, price_toman numeric, price_change_percentage_24h numeric, market_cap_usd numeric, total_volume_usd numeric, last_updated timestamp with time zone, total_count bigint)
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
    SELECT
        ca.coingecko_id,
        ca.symbol,
        ca.name,
        ca.image_url,
        ca.market_cap_rank,
        ca.current_price_usd,
        ca.price_toman,
        ca.price_change_percentage_24h,
        ca.market_cap_usd,
        ca.total_volume_usd,
        ca.last_updated,
        COUNT(*) OVER() AS total_count
    FROM public.crypto_assets ca
    WHERE ca.is_active = TRUE
      AND (
          NULLIF(BTRIM(p_search), '') IS NULL
          OR ca.name ILIKE '%' || BTRIM(p_search) || '%'
          OR ca.symbol ILIKE '%' || BTRIM(p_search) || '%'
          OR ca.coingecko_id ILIKE '%' || BTRIM(p_search) || '%'
      )
    ORDER BY
        CASE WHEN p_sort = 'rank'
             THEN ca.market_cap_rank END ASC NULLS LAST,
        CASE WHEN p_sort = 'price'
             THEN ca.current_price_usd END DESC NULLS LAST,
        CASE WHEN p_sort = 'market_cap'
             THEN ca.market_cap_usd END DESC NULLS LAST,
        CASE WHEN p_sort = 'volume'
             THEN ca.total_volume_usd END DESC NULLS LAST,
        ca.market_cap_rank ASC NULLS LAST
    LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 100)
    OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$;

-- source owner: postgres; SECURITY DEFINER=false
CREATE OR REPLACE FUNCTION public.get_crypto_market(p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_sort text DEFAULT 'rank'::text, p_trade_only boolean DEFAULT false)
 RETURNS TABLE(coingecko_id text, symbol text, name text, image_url text, market_cap_rank integer, current_price_usd numeric, price_toman numeric, price_change_percentage_24h numeric, market_cap_usd numeric, total_volume_usd numeric, last_updated timestamp with time zone, trade_enabled boolean, total_count bigint)
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
    SELECT
        ca.coingecko_id,
        ca.symbol,
        ca.name,
        ca.image_url,
        ca.market_cap_rank,
        ca.current_price_usd,
        ca.price_toman,
        ca.price_change_percentage_24h,
        ca.market_cap_usd,
        ca.total_volume_usd,
        ca.last_updated,
        EXISTS (
            SELECT 1
            FROM public.market_prices mp
            WHERE mp.symbol = ca.symbol || 'USDT'
              AND mp.updated_at >= NOW() - INTERVAL '1 minute'
              AND mp.price > 0
        ) AS trade_enabled,
        COUNT(*) OVER() AS total_count
    FROM public.crypto_assets ca
    WHERE ca.is_active = TRUE
      AND (
          NULLIF(BTRIM(p_search), '') IS NULL
          OR ca.name ILIKE '%' || BTRIM(p_search) || '%'
          OR ca.symbol ILIKE '%' || BTRIM(p_search) || '%'
          OR ca.coingecko_id ILIKE '%' || BTRIM(p_search) || '%'
      )
      AND (
          NOT COALESCE(p_trade_only, FALSE)
          OR EXISTS (
              SELECT 1
              FROM public.market_prices mp
              WHERE mp.symbol = ca.symbol || 'USDT'
                AND mp.updated_at >= NOW() - INTERVAL '1 minute'
                AND mp.price > 0
          )
      )
    ORDER BY
        CASE WHEN p_sort = 'rank'
             THEN ca.market_cap_rank END ASC NULLS LAST,
        CASE WHEN p_sort = 'price'
             THEN ca.current_price_usd END DESC NULLS LAST,
        CASE WHEN p_sort = 'market_cap'
             THEN ca.market_cap_usd END DESC NULLS LAST,
        CASE WHEN p_sort = 'volume'
             THEN ca.total_volume_usd END DESC NULLS LAST,
        ca.market_cap_rank ASC NULLS LAST
    LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 100)
    OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.execute_demo_trade(p_symbol text, p_side text, p_amount numeric, p_price numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_uid uuid;
    v_symbol text;
    v_base text;
    v_side text;
    v_price numeric;
    v_balance numeric;
    v_asset_balance numeric;
    v_reserved numeric := 0;
    v_available numeric := 0;
    v_gross numeric;
    v_total numeric;
    v_fee numeric;
    v_fee_rate numeric;
    v_order_id uuid;
BEGIN
    v_uid := auth.uid();

    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    IF NOT public.current_account_is_active() THEN
        RAISE EXCEPTION 'Account is inactive';
    END IF;

    v_symbol := upper(trim(p_symbol));
    v_side := lower(trim(p_side));

    IF v_symbol IS NULL
       OR v_symbol !~ '^[A-Z0-9]{2,15}USDT$' THEN
        RAISE EXCEPTION 'Unsupported trading pair';
    END IF;

    v_base := left(v_symbol, length(v_symbol) - 4);

    IF v_side IS NULL OR v_side NOT IN ('buy', 'sell')
       OR v_base = 'USDT' THEN
        RAISE EXCEPTION 'Invalid trade parameters';
    END IF;

    IF p_amount IS NULL OR p_amount <= 0 OR p_amount > 1000000 THEN
        RAISE EXCEPTION 'Invalid amount';
    END IF;

    PERFORM 1
    FROM public.demo_trading_pairs AS dp
    WHERE dp.pair_symbol = v_symbol
      AND dp.quote_asset = 'USDT'
      AND dp.is_enabled IS TRUE
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Trading pair is not enabled';
    END IF;

    SELECT mp.price
    INTO v_price
    FROM public.market_prices AS mp
    WHERE mp.symbol = v_symbol
      AND mp.updated_at >= now() - interval '1 minute'
    FOR SHARE;

    IF NOT FOUND OR v_price IS NULL OR v_price <= 0 THEN
        RAISE EXCEPTION 'Market price unavailable or outdated';
    END IF;

    v_fee_rate := public.get_demo_trading_fee_rate('USDT', 'taker');
    v_gross := round(p_amount * v_price, 8);
    v_fee := round(v_gross * v_fee_rate, 8);

    INSERT INTO public.wallets (user_id)
    VALUES (v_uid)
    ON CONFLICT (user_id) DO NOTHING;

    SELECT balance_usdt
    INTO v_balance
    FROM public.wallets
    WHERE user_id = v_uid
    FOR UPDATE;

    IF v_balance IS NULL THEN
        v_balance := 0;
    END IF;

    IF v_side = 'buy' THEN
        SELECT COALESCE(
            SUM(r.reserved_amount - r.released_amount - r.consumed_amount),
            0
        )
        INTO v_reserved
        FROM public.order_reservations AS r
        WHERE r.user_id = v_uid
          AND r.asset = 'USDT'
          AND r.status = 'reserved';

        v_available := v_balance - v_reserved;
        v_total := v_gross + v_fee;

        IF v_available < v_total THEN
            RAISE EXCEPTION 'Insufficient available USDT balance';
        END IF;

        UPDATE public.wallets
        SET balance_usdt = balance_usdt - v_total
        WHERE user_id = v_uid;

        INSERT INTO public.asset_balances (
            user_id, asset, balance, updated_at
        )
        VALUES (v_uid, v_base, p_amount, now())
        ON CONFLICT (user_id, asset)
        DO UPDATE SET
            balance = public.asset_balances.balance + EXCLUDED.balance,
            updated_at = now();
    ELSE
        INSERT INTO public.asset_balances (user_id, asset, balance)
        VALUES (v_uid, v_base, 0)
        ON CONFLICT (user_id, asset) DO NOTHING;

        SELECT balance
        INTO v_asset_balance
        FROM public.asset_balances
        WHERE user_id = v_uid
          AND asset = v_base
        FOR UPDATE;

        SELECT COALESCE(
            SUM(r.reserved_amount - r.released_amount - r.consumed_amount),
            0
        )
        INTO v_reserved
        FROM public.order_reservations AS r
        WHERE r.user_id = v_uid
          AND r.asset = v_base
          AND r.status = 'reserved';

        v_available := COALESCE(v_asset_balance, 0) - v_reserved;

        IF v_available < p_amount THEN
            RAISE EXCEPTION 'Insufficient available asset balance';
        END IF;

        v_total := v_gross - v_fee;

        UPDATE public.asset_balances
        SET balance = balance - p_amount,
            updated_at = now()
        WHERE user_id = v_uid
          AND asset = v_base;

        UPDATE public.wallets
        SET balance_usdt = balance_usdt + v_total
        WHERE user_id = v_uid;
    END IF;

    INSERT INTO public.orders (
        user_id, symbol, side, order_type, amount, price, status,
        filled_amount, remaining_amount
    )
    VALUES (
        v_uid, v_symbol, v_side, 'market', p_amount, v_price, 'filled',
        p_amount, 0
    )
    RETURNING id INTO v_order_id;

    INSERT INTO public.trades (
        order_id, user_id, symbol, side, amount, price
    )
    VALUES (
        v_order_id, v_uid, v_symbol, v_side, p_amount, v_price
    );

    INSERT INTO public.transactions (
        user_id, currency, amount, transaction_type, description
    )
    VALUES (
        v_uid, 'USDT', v_total, v_side,
        'DigiArz demo trade: ' || v_symbol
    );

    RETURN jsonb_build_object(
        'success', true,
        'order_id', v_order_id,
        'symbol', v_symbol,
        'side', v_side,
        'amount', p_amount,
        'price', v_price,
        'fee', v_fee,
        'total', v_total,
        'currency', 'USDT'
    );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.process_conditional_orders()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_cond record;
  v_res public.order_reservations%ROWTYPE;
  v_market_price numeric;
  v_result jsonb;
  v_execution_order_id uuid;
  v_processed integer:=0;
  v_triggered integer:=0;
  v_rejected integer:=0;
  v_skipped integer:=0;
  v_rows integer;
BEGIN
  IF NOT pg_catalog.pg_try_advisory_xact_lock(739201127) THEN
    RETURN jsonb_build_object('success',true,'message','Another conditional cycle is running','processed',0);
  END IF;

  FOR v_cond IN
    SELECT c.id,c.order_id,c.user_id,c.symbol,c.order_kind,c.trigger_price,c.amount,
           o.filled_amount,o.remaining_amount
    FROM public.conditional_orders c
    JOIN public.orders o ON o.id=c.order_id AND o.user_id=c.user_id
    JOIN public.profiles p ON p.id=c.user_id AND p.is_active IS TRUE
    WHERE c.status='pending' AND o.status='pending' AND o.order_type='conditional'
    ORDER BY c.created_at
    FOR UPDATE OF c,o SKIP LOCKED
  LOOP
    IF v_cond.symbol IS NULL OR v_cond.symbol !~ '^[A-Z0-9]{2,15}USDT$'
       OR v_cond.amount IS NULL OR v_cond.amount<=0
       OR v_cond.trigger_price IS NULL OR v_cond.trigger_price<=0 THEN
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    SELECT mp.price INTO v_market_price
    FROM public.market_prices mp
    WHERE mp.symbol=v_cond.symbol
      AND mp.updated_at>=now()-interval '1 minute'
    FOR SHARE;
    IF NOT FOUND OR v_market_price IS NULL OR v_market_price<=0 THEN
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    IF (v_cond.order_kind='take_profit' AND v_market_price<v_cond.trigger_price)
       OR (v_cond.order_kind='stop_loss' AND v_market_price>v_cond.trigger_price) THEN
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    SELECT * INTO v_res
    FROM public.order_reservations r
    WHERE r.order_id=v_cond.order_id AND r.user_id=v_cond.user_id
    FOR UPDATE;
    IF NOT FOUND OR v_res.status<>'reserved'
       OR v_res.asset<>left(v_cond.symbol,length(v_cond.symbol)-4)
       OR v_res.reserved_amount<v_cond.amount
       OR v_res.consumed_amount<0
       OR v_res.consumed_amount+v_res.released_amount>v_res.reserved_amount THEN
      UPDATE public.conditional_orders
      SET attempt_count=attempt_count+1,last_error='Reservation validation failed',updated_at=now()
      WHERE id=v_cond.id;
      v_skipped:=v_skipped+1; CONTINUE;
    END IF;

    BEGIN
      -- Release this order's own reservation inside the same transaction before
      -- calling the market engine; if execution fails, this subtransaction rolls back.
      UPDATE public.order_reservations
      SET released_amount=reserved_amount-consumed_amount,
          status='released',updated_at=now()
      WHERE id=v_res.id AND status='reserved';

      PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_cond.user_id::text,true);
      PERFORM pg_catalog.set_config('request.jwt.claims',
        pg_catalog.jsonb_build_object('sub',v_cond.user_id::text,'role','authenticated')::text,true);

      v_result:=public.execute_demo_trade(v_cond.symbol,'sell',v_cond.amount,v_market_price);
      IF COALESCE((v_result->>'success')::boolean,false) IS NOT TRUE THEN
        RAISE EXCEPTION 'Market engine did not confirm conditional execution';
      END IF;
      v_execution_order_id:=(v_result->>'order_id')::uuid;

      UPDATE public.order_reservations
      SET consumed_amount=reserved_amount,released_amount=0,status='consumed',updated_at=now()
      WHERE id=v_res.id AND status='released'
        AND consumed_amount=0 AND released_amount=reserved_amount;
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Conditional reservation consumption update failed'; END IF;

      UPDATE public.orders
      SET status='filled',filled_amount=amount,remaining_amount=0
      WHERE id=v_cond.order_id AND user_id=v_cond.user_id AND status='pending';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Conditional parent order update failed'; END IF;

      UPDATE public.conditional_orders
      SET status='filled',execution_order_id=v_execution_order_id,
          executed_price=(v_result->>'price')::numeric,
          triggered_at=now(),executed_at=now(),last_error=NULL,updated_at=now()
      WHERE id=v_cond.id AND status='pending';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Conditional order completion update failed'; END IF;

      PERFORM pg_catalog.set_config('request.jwt.claim.sub','',true);
      PERFORM pg_catalog.set_config('request.jwt.claims','',true);
      v_processed:=v_processed+1;
      v_triggered:=v_triggered+1;
    EXCEPTION WHEN OTHERS THEN
      PERFORM pg_catalog.set_config('request.jwt.claim.sub','',true);
      PERFORM pg_catalog.set_config('request.jwt.claims','',true);
      -- The failed execution block rolled back the reservation release.
      UPDATE public.conditional_orders
      SET attempt_count=attempt_count+1,last_error=left(SQLERRM,500),updated_at=now()
      WHERE id=v_cond.id;
      SELECT * INTO v_res FROM public.order_reservations WHERE order_id=v_cond.order_id AND user_id=v_cond.user_id FOR UPDATE;
      IF FOUND AND (SELECT attempt_count FROM public.conditional_orders WHERE id=v_cond.id)>=10
         AND v_res.status='reserved'
         AND v_res.consumed_amount>=0
         AND v_res.consumed_amount+v_res.released_amount<=v_res.reserved_amount THEN
        UPDATE public.order_reservations
        SET released_amount=reserved_amount-consumed_amount,status='released',updated_at=now()
        WHERE id=v_res.id;
        UPDATE public.orders SET status='rejected',remaining_amount=amount-filled_amount
        WHERE id=v_cond.order_id AND user_id=v_cond.user_id AND status='pending';
        UPDATE public.conditional_orders
        SET status='rejected',updated_at=now()
        WHERE id=v_cond.id AND status='pending';
        v_rejected:=v_rejected+1;
      ELSE
        v_skipped:=v_skipped+1;
      END IF;
    END;
  END LOOP;

  RETURN jsonb_build_object('success',true,'processed',v_processed,
    'triggered',v_triggered,'rejected',v_rejected,'skipped',v_skipped);
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.cancel_conditional_exit_order(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_cond public.conditional_orders%ROWTYPE;
  v_res public.order_reservations%ROWTYPE;
  v_rows integer;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;

  SELECT * INTO v_cond
  FROM public.conditional_orders
  WHERE order_id=p_order_id AND user_id=v_uid
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Conditional order not found'; END IF;
  IF v_cond.status <> 'pending' THEN RAISE EXCEPTION 'Conditional order cannot be cancelled'; END IF;

  SELECT * INTO v_res
  FROM public.order_reservations
  WHERE order_id=p_order_id AND user_id=v_uid
  FOR UPDATE;
  IF NOT FOUND OR v_res.status <> 'reserved'
     OR v_res.consumed_amount < 0
     OR v_res.consumed_amount+v_res.released_amount > v_res.reserved_amount THEN
    RAISE EXCEPTION 'Valid active reservation not found';
  END IF;

  UPDATE public.order_reservations
  SET released_amount=reserved_amount-consumed_amount,
      status=CASE WHEN consumed_amount>=reserved_amount THEN 'consumed' ELSE 'released' END,
      updated_at=now()
  WHERE id=v_res.id AND status='reserved';
  GET DIAGNOSTICS v_rows=ROW_COUNT;
  IF v_rows<>1 THEN RAISE EXCEPTION 'Reservation release failed'; END IF;

  UPDATE public.orders
  SET status='cancelled',remaining_amount=amount-filled_amount
  WHERE id=p_order_id AND user_id=v_uid AND order_type='conditional'
    AND status IN ('pending','partially_filled');
  GET DIAGNOSTICS v_rows=ROW_COUNT;
  IF v_rows<>1 THEN RAISE EXCEPTION 'Order cancellation failed'; END IF;

  UPDATE public.conditional_orders
  SET status='cancelled',updated_at=now()
  WHERE id=v_cond.id AND status='pending';
  GET DIAGNOSTICS v_rows=ROW_COUNT;
  IF v_rows<>1 THEN RAISE EXCEPTION 'Conditional order cancellation failed'; END IF;

  RETURN jsonb_build_object('success',true,'status','cancelled','order_id',p_order_id,
    'released_amount',v_res.reserved_amount-v_res.consumed_amount);
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.get_my_order_reservations(p_order_ids uuid[])
 RETURNS TABLE(order_id uuid, asset text, reserved_amount numeric, consumed_amount numeric, released_amount numeric, status text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select
    r.order_id,
    r.asset,
    r.reserved_amount,
    r.consumed_amount,
    r.released_amount,
    r.status
  from public.order_reservations as r
  where (select auth.uid()) is not null
    and r.user_id = (select auth.uid())
    and p_order_ids is not null
    and cardinality(p_order_ids) between 1 and 100
    and r.order_id = any(p_order_ids);
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.process_limit_orders()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_order RECORD;
    v_reservation RECORD;
    v_market_price numeric;
    v_qty numeric;
    v_gross numeric;
    v_fee numeric;
    v_fee_rate numeric;
    v_total numeric;
    v_net numeric;
    v_remaining numeric;
    v_new_filled numeric;
    v_new_remaining numeric;
    v_consumed numeric;
    v_released numeric;
    v_target_remaining_reserve numeric;
    v_base_asset text;
    v_processed integer := 0;
    v_partial integer := 0;
    v_completed integer := 0;
    v_skipped integer := 0;
    v_rows integer;
BEGIN
    IF NOT pg_catalog.pg_try_advisory_xact_lock(739201126) THEN
        RETURN jsonb_build_object(
            'success', true,
            'message', 'Another execution cycle is running',
            'processed', 0
        );
    END IF;

    FOR v_order IN
        SELECT
            o.id,
            o.user_id,
            o.symbol,
            o.side,
            o.amount,
            o.price,
            o.filled_amount,
            o.remaining_amount
        FROM public.orders AS o
        WHERE o.order_type = 'limit'
          AND o.status IN ('pending', 'partially_filled')
          AND o.remaining_amount > 0
          AND EXISTS (SELECT 1 FROM public.profiles AS p WHERE p.id = o.user_id AND p.is_active IS TRUE)
        ORDER BY o.created_at ASC
        FOR UPDATE SKIP LOCKED
    LOOP
        IF v_order.symbol IS NULL
           OR v_order.symbol !~ '^[A-Z0-9]{2,15}USDT$'
           OR v_order.side IS NULL
           OR v_order.side NOT IN ('buy', 'sell')
           OR v_order.amount IS NULL
           OR v_order.amount <= 0
           OR v_order.price IS NULL
           OR v_order.price <= 0
           OR v_order.remaining_amount IS NULL
           OR v_order.remaining_amount <= 0 THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        v_base_asset := left(v_order.symbol, length(v_order.symbol) - 4);

        IF v_base_asset = '' OR v_base_asset = 'USDT' THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        IF NOT EXISTS (
            SELECT 1
            FROM public.demo_trading_pairs AS p
            WHERE p.pair_symbol = v_order.symbol
              AND p.quote_asset = 'USDT'
              AND p.is_enabled IS TRUE
        ) THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        SELECT mp.price
        INTO v_market_price
        FROM public.market_prices AS mp
        WHERE mp.symbol = v_order.symbol
          AND mp.updated_at >= now() - interval '1 minute';

        IF NOT FOUND OR v_market_price IS NULL OR v_market_price <= 0 THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        IF v_order.side = 'buy' AND v_market_price > v_order.price THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        IF v_order.side = 'sell' AND v_market_price < v_order.price THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        SELECT
            r.id,
            r.user_id,
            r.asset,
            r.reserved_amount,
            r.consumed_amount,
            r.released_amount,
            r.status
        INTO v_reservation
        FROM public.order_reservations AS r
        WHERE r.order_id = v_order.id
        FOR UPDATE;

        IF NOT FOUND
           OR v_reservation.user_id <> v_order.user_id
           OR v_reservation.status <> 'reserved'
           OR v_reservation.reserved_amount <= 0
           OR v_reservation.consumed_amount < 0
           OR v_reservation.released_amount < 0
           OR v_reservation.consumed_amount + v_reservation.released_amount
                > v_reservation.reserved_amount THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        -- Keep the same wallet-first lock order as trade placement.
        PERFORM 1
        FROM public.wallets AS w
        WHERE w.user_id = v_order.user_id
        FOR UPDATE;

        IF NOT FOUND THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        v_remaining := v_order.remaining_amount;
        v_qty := LEAST(v_remaining, v_order.amount * 0.25);

        IF v_qty <= 0 THEN
            v_skipped := v_skipped + 1;
            CONTINUE;
        END IF;

        v_gross := v_qty * v_market_price;
        v_fee_rate := public.get_demo_trading_fee_rate('USDT', 'maker');
        v_fee := v_gross * v_fee_rate;

        IF v_order.side = 'buy' THEN
            v_total := v_gross + v_fee;
            v_net := 0;

            IF v_reservation.asset <> 'USDT'
               OR v_reservation.consumed_amount
                  + v_reservation.released_amount + v_total
                  > v_reservation.reserved_amount THEN
                v_skipped := v_skipped + 1;
                CONTINUE;
            END IF;

            UPDATE public.wallets
            SET balance_usdt = balance_usdt - v_total
            WHERE user_id = v_order.user_id
              AND balance_usdt >= v_total;

            IF NOT FOUND THEN
                v_skipped := v_skipped + 1;
                CONTINUE;
            END IF;

            INSERT INTO public.asset_balances (
                user_id, asset, balance, updated_at
            )
            VALUES (
                v_order.user_id, v_base_asset, v_qty, now()
            )
            ON CONFLICT (user_id, asset)
            DO UPDATE SET
                balance = public.asset_balances.balance + EXCLUDED.balance,
                updated_at = now();
        ELSE
            v_total := 0;
            v_net := v_gross - v_fee;

            IF v_reservation.asset <> v_base_asset
               OR v_reservation.consumed_amount
                  + v_reservation.released_amount + v_qty
                  > v_reservation.reserved_amount THEN
                v_skipped := v_skipped + 1;
                CONTINUE;
            END IF;

            UPDATE public.asset_balances
            SET balance = balance - v_qty,
                updated_at = now()
            WHERE user_id = v_order.user_id
              AND asset = v_base_asset
              AND balance >= v_qty;

            IF NOT FOUND THEN
                v_skipped := v_skipped + 1;
                CONTINUE;
            END IF;

            UPDATE public.wallets
            SET balance_usdt = balance_usdt + v_net
            WHERE user_id = v_order.user_id;

            IF NOT FOUND THEN
                RAISE EXCEPTION 'Wallet not found for order %', v_order.id;
            END IF;
        END IF;

        v_new_filled := v_order.filled_amount + v_qty;
        v_new_remaining := GREATEST(v_order.amount - v_new_filled, 0);

        UPDATE public.orders
        SET filled_amount = v_new_filled,
            remaining_amount = v_new_remaining,
            status = CASE
                WHEN v_new_remaining <= 0 THEN 'filled'
                ELSE 'partially_filled'
            END
        WHERE id = v_order.id
          AND user_id = v_order.user_id;

        GET DIAGNOSTICS v_rows = ROW_COUNT;

        IF v_rows <> 1 THEN
            RAISE EXCEPTION 'Order update failed for order %', v_order.id;
        END IF;

        IF v_order.side = 'buy' THEN
            v_consumed := v_reservation.consumed_amount + v_total;
            v_target_remaining_reserve :=
                v_new_remaining * v_order.price * (1 + v_fee_rate);
        ELSE
            v_consumed := v_reservation.consumed_amount + v_qty;
            v_target_remaining_reserve := v_new_remaining;
        END IF;

        v_released := GREATEST(
            v_reservation.released_amount,
            v_reservation.reserved_amount
                - v_consumed
                - v_target_remaining_reserve
        );

        v_released := LEAST(
            v_released,
            v_reservation.reserved_amount - v_consumed
        );

        UPDATE public.order_reservations
        SET consumed_amount = v_consumed,
            released_amount = v_released,
            status = CASE
                WHEN v_new_remaining <= 0 THEN
                    CASE WHEN v_released > 0 THEN 'released'
                         ELSE 'consumed' END
                ELSE 'reserved'
            END,
            updated_at = now()
        WHERE id = v_reservation.id
          AND order_id = v_order.id
          AND user_id = v_order.user_id
          AND status = 'reserved';

        GET DIAGNOSTICS v_rows = ROW_COUNT;

        IF v_rows <> 1 THEN
            RAISE EXCEPTION 'Reservation update failed for order %', v_order.id;
        END IF;

        INSERT INTO public.trades (
            order_id, user_id, symbol, side, amount, price
        )
        VALUES (
            v_order.id, v_order.user_id, v_order.symbol,
            v_order.side, v_qty, v_market_price
        );

        IF v_order.side = 'buy' THEN
            INSERT INTO public.transactions (
                user_id, currency, amount, transaction_type, description
            )
            VALUES (
                v_order.user_id, 'USDT', v_total,
                'limit_buy', 'Limit buy execution: ' || v_order.symbol
            );
        ELSE
            INSERT INTO public.transactions (
                user_id, currency, amount, transaction_type, description
            )
            VALUES (
                v_order.user_id, 'USDT', v_net,
                'limit_sell', 'Limit sell execution: ' || v_order.symbol
            );
        END IF;

        v_processed := v_processed + 1;

        IF v_new_remaining <= 0 THEN
            v_completed := v_completed + 1;
        ELSE
            v_partial := v_partial + 1;
        END IF;
    END LOOP;

    RETURN jsonb_build_object(
        'success', true,
        'processed', v_processed,
        'partially_filled', v_partial,
        'completed', v_completed,
        'skipped', v_skipped,
        'fee_rate', v_fee_rate
    );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.cancel_limit_order(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_uid uuid := auth.uid();
    v_order public.orders%ROWTYPE;
    v_rows integer;
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    SELECT *
    INTO v_order
    FROM public.orders
    WHERE id = p_order_id
      AND user_id = v_uid
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order not found';
    END IF;

    IF v_order.order_type <> 'limit' THEN
        RAISE EXCEPTION 'Only limit orders can be cancelled here';
    END IF;

    IF v_order.status NOT IN ('pending', 'partially_filled') THEN
        RAISE EXCEPTION 'Order cannot be cancelled';
    END IF;

    UPDATE public.order_reservations
    SET released_amount = reserved_amount - consumed_amount,
        status = CASE
            WHEN consumed_amount >= reserved_amount THEN 'consumed'
            ELSE 'released'
        END,
        updated_at = now()
    WHERE order_id = p_order_id
      AND user_id = v_uid
      AND status = 'reserved'
      AND consumed_amount >= 0
      AND released_amount >= 0
      AND consumed_amount + released_amount <= reserved_amount;

    GET DIAGNOSTICS v_rows = ROW_COUNT;

    IF v_rows <> 1 THEN
        RAISE EXCEPTION
            'Cannot cancel order: exactly one valid active reservation is required';
    END IF;

    UPDATE public.orders
    SET status = 'cancelled',
        remaining_amount = amount - filled_amount
    WHERE id = p_order_id
      AND user_id = v_uid;

    GET DIAGNOSTICS v_rows = ROW_COUNT;

    IF v_rows <> 1 THEN
        RAISE EXCEPTION 'Order cancellation update failed';
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'order_id', p_order_id,
        'status', 'cancelled',
        'filled_amount', v_order.filled_amount,
        'remaining_amount', v_order.amount - v_order.filled_amount
    );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.place_limit_order(p_symbol text, p_side text, p_amount numeric, p_limit_price numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_uid uuid;
    v_symbol text;
    v_side text;
    v_base_asset text;
    v_asset text;
    v_wallet_balance numeric := 0;
    v_asset_balance numeric := 0;
    v_reserved_balance numeric := 0;
    v_required_amount numeric := 0;
    v_order_id uuid;
    v_fee_rate numeric;
BEGIN
    v_uid := auth.uid();

    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    IF NOT public.current_account_is_active() THEN
        RAISE EXCEPTION 'Account is inactive';
    END IF;

    v_symbol := upper(btrim(p_symbol));
    v_side := lower(btrim(p_side));

    IF v_symbol IS NULL
       OR v_symbol !~ '^[A-Z0-9]{2,15}USDT$' THEN
        RAISE EXCEPTION 'Invalid trading symbol';
    END IF;

    IF v_side IS NULL OR v_side NOT IN ('buy', 'sell') THEN
        RAISE EXCEPTION 'Order side must be buy or sell';
    END IF;

    IF p_amount IS NULL OR p_amount <= 0 OR p_amount > 1000000 THEN
        RAISE EXCEPTION 'Invalid order amount';
    END IF;

    IF p_limit_price IS NULL OR p_limit_price <= 0 THEN
        RAISE EXCEPTION 'Invalid limit price';
    END IF;

    v_base_asset := left(v_symbol, length(v_symbol) - 4);

    IF v_base_asset = '' OR v_base_asset = 'USDT' THEN
        RAISE EXCEPTION 'Invalid base asset';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.demo_trading_pairs AS p
        WHERE p.pair_symbol = v_symbol
          AND p.quote_asset = 'USDT'
          AND p.is_enabled IS TRUE
    ) THEN
        RAISE EXCEPTION 'Trading pair is not enabled';
    END IF;

    SELECT w.balance_usdt
    INTO v_wallet_balance
    FROM public.wallets AS w
    WHERE w.user_id = v_uid
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'User wallet not found';
    END IF;

    v_fee_rate := public.get_demo_trading_fee_rate('USDT', 'maker');
    IF v_side = 'buy' THEN
        v_asset := 'USDT';
        v_required_amount := p_amount * p_limit_price * (1 + v_fee_rate);

        SELECT COALESCE(
            SUM(GREATEST(
                r.reserved_amount - r.consumed_amount - r.released_amount,
                0
            )),
            0
        )
        INTO v_reserved_balance
        FROM public.order_reservations AS r
        WHERE r.user_id = v_uid
          AND r.asset = v_asset
          AND r.status = 'reserved';

        IF v_wallet_balance - v_reserved_balance < v_required_amount THEN
            RAISE EXCEPTION 'Insufficient available USDT balance';
        END IF;
    ELSE
        v_asset := v_base_asset;

        SELECT COALESCE(ab.balance, 0)
        INTO v_asset_balance
        FROM public.asset_balances AS ab
        WHERE ab.user_id = v_uid
          AND ab.asset = v_asset
        FOR UPDATE;

        IF NOT FOUND THEN
            v_asset_balance := 0;
        END IF;

        SELECT COALESCE(
            SUM(GREATEST(
                r.reserved_amount - r.consumed_amount - r.released_amount,
                0
            )),
            0
        )
        INTO v_reserved_balance
        FROM public.order_reservations AS r
        WHERE r.user_id = v_uid
          AND r.asset = v_asset
          AND r.status = 'reserved';

        IF v_asset_balance - v_reserved_balance < p_amount THEN
            RAISE EXCEPTION 'Insufficient available asset balance';
        END IF;

        v_required_amount := p_amount;
    END IF;

    INSERT INTO public.orders (
        user_id, symbol, side, order_type, amount, price, status,
        filled_amount, remaining_amount
    )
    VALUES (
        v_uid, v_symbol, v_side, 'limit', p_amount, p_limit_price,
        'pending', 0, p_amount
    )
    RETURNING id INTO v_order_id;

    INSERT INTO public.order_reservations (
        order_id, user_id, asset, reserved_amount,
        released_amount, consumed_amount, status
    )
    VALUES (
        v_order_id, v_uid, v_asset, v_required_amount,
        0, 0, 'reserved'
    );

    RETURN jsonb_build_object(
        'success', true,
        'message', 'Limit order placed successfully',
        'order_id', v_order_id,
        'symbol', v_symbol,
        'side', v_side,
        'order_type', 'limit',
        'amount', p_amount,
        'limit_price', p_limit_price,
        'reserved_asset', v_asset,
        'reserved_amount', v_required_amount,
        'fee_rate', v_fee_rate,
        'status', 'pending'
    );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION private.guard_active_account_writes()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_active boolean;
begin
  select p.is_active into v_active
  from public.profiles p
  where p.id = new.user_id
  for share;

  if coalesce(v_active, false) is not true then
    raise exception 'Account is inactive; reactivate the account before trading';
  end if;

  return new;
end;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.current_account_is_active()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce((
    select p.is_active
    from public.profiles p
    where p.id = auth.uid()
  ), false);
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.reactivate_my_account()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid uuid := auth.uid();
  v_auth_time bigint;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  v_auth_time := nullif(auth.jwt() ->> 'auth_time', '')::bigint;
  if v_auth_time is null
     or v_auth_time > extract(epoch from pg_catalog.now())::bigint
     or extract(epoch from pg_catalog.now())::bigint - v_auth_time > 300 then
    raise exception 'Recent re-authentication required to reactivate this account';
  end if;

  update public.profiles
  set is_active = true,
      deactivated_at = null
  where id = v_uid
    and is_active is false;

  if not found and not exists (
    select 1 from public.profiles p where p.id = v_uid and p.is_active is true
  ) then
    raise exception 'Account profile not found';
  end if;

  return jsonb_build_object('success', true, 'status', 'active');
end;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.place_conditional_exit_order(p_symbol text, p_order_kind text, p_amount numeric, p_trigger_price numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_symbol text := upper(btrim(p_symbol));
  v_kind text := lower(btrim(p_order_kind));
  v_base text;
  v_wallet numeric;
  v_balance numeric;
  v_reserved numeric := 0;
  v_order_id uuid;
  v_conditional_id uuid;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;
  IF v_symbol IS NULL OR v_symbol !~ '^[A-Z0-9]{2,15}USDT$' THEN
    RAISE EXCEPTION 'Invalid trading symbol';
  END IF;
  IF v_kind NOT IN ('take_profit','stop_loss') THEN RAISE EXCEPTION 'Invalid conditional order kind'; END IF;
  IF p_amount IS NULL OR p_amount <= 0 OR p_amount > 1000000 THEN
    RAISE EXCEPTION 'Invalid order amount';
  END IF;
  IF p_trigger_price IS NULL OR p_trigger_price <= 0 THEN
    RAISE EXCEPTION 'Invalid trigger price';
  END IF;
  v_base := left(v_symbol,length(v_symbol)-4);
  IF v_base IS NULL OR v_base='' OR v_base='USDT' THEN RAISE EXCEPTION 'Invalid base asset'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.demo_trading_pairs p
    WHERE p.pair_symbol=v_symbol AND p.quote_asset='USDT' AND p.is_enabled IS TRUE
  ) THEN RAISE EXCEPTION 'Trading pair is not enabled'; END IF;

  SELECT w.balance_usdt INTO v_wallet
  FROM public.wallets w WHERE w.user_id=v_uid FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'User wallet not found'; END IF;

  SELECT ab.balance INTO v_balance
  FROM public.asset_balances ab
  WHERE ab.user_id=v_uid AND ab.asset=v_base FOR UPDATE;
  IF NOT FOUND THEN v_balance:=0; END IF;

  SELECT COALESCE(sum(greatest(r.reserved_amount-r.consumed_amount-r.released_amount,0)),0)
  INTO v_reserved
  FROM public.order_reservations r
  WHERE r.user_id=v_uid AND r.asset=v_base AND r.status='reserved';

  IF v_balance-v_reserved < p_amount THEN
    RAISE EXCEPTION 'Insufficient available asset balance';
  END IF;

  INSERT INTO public.orders(
    user_id,symbol,side,order_type,amount,price,status,filled_amount,remaining_amount
  ) VALUES(v_uid,v_symbol,'sell','conditional',p_amount,p_trigger_price,'pending',0,p_amount)
  RETURNING id INTO v_order_id;

  INSERT INTO public.order_reservations(
    order_id,user_id,asset,reserved_amount,released_amount,consumed_amount,status
  ) VALUES(v_order_id,v_uid,v_base,p_amount,0,0,'reserved');

  INSERT INTO public.conditional_orders(
    order_id,user_id,symbol,side,order_kind,trigger_price,amount
  ) VALUES(v_order_id,v_uid,v_symbol,'sell',v_kind,p_trigger_price,p_amount)
  RETURNING id INTO v_conditional_id;

  RETURN jsonb_build_object(
    'success',true,'conditional_order_id',v_conditional_id,'order_id',v_order_id,
    'symbol',v_symbol,'side','sell','order_kind',v_kind,'trigger_price',p_trigger_price,
    'amount',p_amount,'reserved_asset',v_base,'reserved_amount',p_amount,'status','pending'
  );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.get_demo_trading_fee_rate(p_quote_asset text, p_liquidity_type text)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_rate numeric;
BEGIN
    IF p_liquidity_type NOT IN ('maker', 'taker') THEN
        RAISE EXCEPTION 'Invalid liquidity type';
    END IF;

    SELECT CASE WHEN p_liquidity_type = 'maker'
                THEN f.maker_fee_rate ELSE f.taker_fee_rate END
      INTO v_rate
      FROM public.demo_trading_fees AS f
     WHERE f.quote_asset = upper(btrim(p_quote_asset))
       AND f.is_enabled IS TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Trading fee is not configured for quote asset %', p_quote_asset;
    END IF;

    RETURN v_rate;
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION private.is_super_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from private.admin_users a
    where a.user_id = (select auth.uid())
      and a.role = 'super_admin'
  );
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.deactivate_my_account()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_cancelled integer:=0;
  v_released integer:=0;
  v_cond_cancelled integer:=0;
  v_cond_released integer:=0;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;

  UPDATE public.profiles
  SET is_active=false,deactivated_at=pg_catalog.now()
  WHERE id=v_uid AND is_active IS TRUE;

  IF NOT FOUND THEN
    IF EXISTS(SELECT 1 FROM public.profiles p WHERE p.id=v_uid AND p.is_active IS FALSE) THEN
      RETURN jsonb_build_object('success',true,'status','inactive',
        'cancelled_orders',0,'released_reservations',0);
    END IF;
    RAISE EXCEPTION 'Account profile not found';
  END IF;

  UPDATE public.order_reservations r
  SET released_amount=r.reserved_amount-r.consumed_amount,
      status=CASE WHEN r.consumed_amount>=r.reserved_amount THEN 'consumed' ELSE 'released' END,
      updated_at=pg_catalog.now()
  FROM public.orders o
  WHERE r.order_id=o.id AND r.user_id=v_uid AND o.user_id=v_uid
    AND o.order_type='limit' AND o.status IN ('pending','partially_filled')
    AND r.status='reserved' AND r.consumed_amount>=0 AND r.consumed_amount<=r.reserved_amount;
  GET DIAGNOSTICS v_released=ROW_COUNT;

  UPDATE public.orders SET status='cancelled',remaining_amount=amount-filled_amount
  WHERE user_id=v_uid AND order_type='limit' AND status IN ('pending','partially_filled');
  GET DIAGNOSTICS v_cancelled=ROW_COUNT;

  UPDATE public.order_reservations r
  SET released_amount=r.reserved_amount-r.consumed_amount,
      status=CASE WHEN r.consumed_amount>=r.reserved_amount THEN 'consumed' ELSE 'released' END,
      updated_at=pg_catalog.now()
  FROM public.orders o JOIN public.conditional_orders c ON c.order_id=o.id
  WHERE r.order_id=o.id AND r.user_id=v_uid AND o.user_id=v_uid
    AND o.order_type='conditional' AND o.status='pending' AND c.status='pending'
    AND r.status='reserved' AND r.consumed_amount>=0
    AND r.consumed_amount<=r.reserved_amount;
  GET DIAGNOSTICS v_cond_released=ROW_COUNT;

  UPDATE public.orders SET status='cancelled',remaining_amount=amount-filled_amount
  WHERE user_id=v_uid AND order_type='conditional' AND status='pending';
  GET DIAGNOSTICS v_cond_cancelled=ROW_COUNT;

  -- The child Limit orders above have already been cancelled and released.
  -- Mirror their final state into triggered Stop-Limit parent records.
  UPDATE public.orders parent
  SET status=CASE child.status WHEN 'filled' THEN 'filled'
                               WHEN 'rejected' THEN 'rejected'
                               ELSE 'cancelled' END,
      filled_amount=child.filled_amount,
      remaining_amount=child.remaining_amount
  FROM public.conditional_orders c
  JOIN public.orders child ON child.id=c.execution_order_id AND child.user_id=c.user_id
  WHERE parent.id=c.order_id AND parent.user_id=c.user_id
    AND c.user_id=v_uid AND c.order_kind='stop_limit'
    AND c.status='triggered' AND parent.status='triggered';

  UPDATE public.conditional_orders
  SET status=CASE
    WHEN EXISTS (
      SELECT 1 FROM public.orders child
      WHERE child.id=conditional_orders.execution_order_id
        AND child.status='filled'
    ) THEN 'filled'
    WHEN EXISTS (
      SELECT 1 FROM public.orders child
      WHERE child.id=conditional_orders.execution_order_id
        AND child.status='rejected'
    ) THEN 'rejected'
    ELSE 'cancelled'
  END,
  updated_at=pg_catalog.now()
  WHERE user_id=v_uid AND order_kind='stop_limit' AND status='triggered';

  UPDATE public.conditional_orders
  SET status='cancelled',updated_at=pg_catalog.now()
  WHERE user_id=v_uid AND status='pending';

  RETURN jsonb_build_object('success',true,'status','inactive',
    'cancelled_orders',v_cancelled+v_cond_cancelled,
    'released_reservations',v_released+v_cond_released);
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.get_admin_market_listings()
 RETURNS TABLE(coingecko_id text, symbol text, name text, image_url text, market_cap_rank integer, current_price_usd numeric, price_toman numeric, price_change_percentage_24h numeric, total_volume_usd numeric, last_updated timestamp with time zone, added_at timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    ca.coingecko_id,
    ca.symbol,
    ca.name,
    ca.image_url,
    ca.market_cap_rank,
    CASE
      WHEN mp.updated_at >= pg_catalog.now() - interval '2 minutes'
       AND mp.source = 'CoinGecko'
       AND mp.price > 0
      THEN mp.price
      ELSE NULL
    END AS current_price_usd,
    ca.price_toman,
    ca.price_change_percentage_24h,
    ca.total_volume_usd,
    mp.updated_at AS last_updated,
    l.created_at AS added_at
  FROM public.admin_market_listings AS l
  JOIN public.crypto_assets AS ca ON ca.coingecko_id = l.coingecko_id
  LEFT JOIN public.market_prices AS mp
    ON mp.symbol = pg_catalog.upper(ca.symbol) || 'USDT'
  WHERE ca.is_active IS TRUE
  ORDER BY l.created_at DESC, ca.market_cap_rank ASC NULLS LAST;
$function$;

-- source owner: postgres; SECURITY DEFINER=false
CREATE OR REPLACE FUNCTION public.is_current_user_super_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$ select private.is_current_user_super_admin(); $function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.admin_remove_market_listing(p_coingecko_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_admin uuid := auth.uid();
  v_deleted integer;
BEGIN
  IF v_admin IS NULL OR NOT private.is_super_admin() THEN
    RAISE EXCEPTION 'Super administrator access required' USING errcode = '42501';
  END IF;
  DELETE FROM public.admin_market_listings
  WHERE coingecko_id = btrim(p_coingecko_id);
  GET DIAGNOSTICS v_deleted = ROW_COUNT;
  RETURN jsonb_build_object('success', true, 'removed', v_deleted > 0);
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION private.is_current_user_super_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select (select auth.uid()) is not null and private.is_super_admin();
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION private.admin_list_users()
 RETURNS TABLE(user_id uuid, email text, is_active boolean, created_at timestamp with time zone, balance_usdt numeric, balance_irr numeric)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if auth.uid() is null or not private.is_super_admin() then
    raise exception 'Super administrator access required' using errcode = '42501';
  end if;
  return query
    select p.id, p.email, p.is_active, p.created_at,
           coalesce(w.balance_usdt, 0), coalesce(w.balance_irr, 0)
    from public.profiles p
    left join public.wallets w on w.user_id = p.id
    order by p.created_at desc nulls last, p.id;
end;
$function$;

-- source owner: postgres; SECURITY DEFINER=false
CREATE OR REPLACE FUNCTION public.admin_adjust_wallet(p_user_id uuid, p_currency text, p_direction text, p_amount numeric, p_reason text)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$ select private.admin_adjust_wallet(p_user_id,p_currency,p_direction,p_amount,p_reason); $function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION private.admin_adjust_wallet(p_user_id uuid, p_currency text, p_direction text, p_amount numeric, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_admin uuid := auth.uid();
  v_currency text := upper(btrim(p_currency));
  v_direction text := lower(btrim(p_direction));
  v_reason text := btrim(p_reason);
  v_before numeric;
  v_after numeric;
  v_reserved numeric := 0;
  v_delta numeric;
  v_storage_delta numeric;
begin
  if v_admin is null or not private.is_super_admin() then
    raise exception 'Super administrator access required' using errcode = '42501';
  end if;
  if p_user_id is null or not exists (select 1 from public.profiles p where p.id = p_user_id) then
    raise exception 'Target account not found';
  end if;
  if v_currency not in ('USDT','TOMAN') then
    raise exception 'Currency must be USDT or TOMAN';
  end if;
  if v_direction not in ('credit','debit') then
    raise exception 'Direction must be credit or debit';
  end if;
  if p_amount is null or p_amount <= 0 or p_amount > 1000000000000 then
    raise exception 'Invalid adjustment amount';
  end if;
  if v_reason is null or char_length(v_reason) < 5 or char_length(v_reason) > 500 then
    raise exception 'Reason must contain 5 to 500 characters';
  end if;

  insert into public.wallets(user_id) values (p_user_id)
  on conflict (user_id) do nothing;
  select case when v_currency = 'USDT' then w.balance_usdt else w.balance_irr / 10 end
  into v_before from public.wallets w where w.user_id = p_user_id for update;

  v_delta := case when v_direction = 'credit' then p_amount else -p_amount end;
  v_storage_delta := case when v_currency = 'TOMAN' then v_delta * 10 else v_delta end;
  if v_currency = 'USDT' and v_direction = 'debit' then
    select coalesce(sum(greatest(r.reserved_amount-r.consumed_amount-r.released_amount,0)),0)
    into v_reserved from public.order_reservations r
    where r.user_id = p_user_id and r.asset = 'USDT' and r.status = 'reserved';
    if v_before - v_reserved < p_amount then
      raise exception 'Insufficient available USDT; funds reserved by open orders cannot be withdrawn';
    end if;
  elsif v_direction = 'debit' and v_before < p_amount then
    raise exception 'Insufficient wallet balance';
  end if;

  v_after := v_before + v_delta;
  if v_currency = 'USDT' then
    update public.wallets set balance_usdt = v_after where user_id = p_user_id;
  else
    update public.wallets set balance_irr = v_after * 10 where user_id = p_user_id;
  end if;
  insert into public.transactions(user_id,currency,amount,transaction_type,description)
  values (p_user_id,case when v_currency='TOMAN' then 'IRR' else 'USDT' end,v_storage_delta,'admin_adjustment','مدیریت اعتبار آزمایشی: ' || v_reason);
  insert into private.admin_wallet_adjustments(admin_user_id,target_user_id,currency,direction,amount,balance_before,balance_after,reason)
  values (v_admin,p_user_id,v_currency,v_direction,p_amount,v_before,v_after,v_reason);
  return jsonb_build_object('success',true,'user_id',p_user_id,'currency',v_currency,'direction',v_direction,'amount',p_amount,'balance_before',v_before,'balance_after',v_after);
end;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.recover_stale_crypto_assets_sync()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_retry_page integer;
BEGIN
  PERFORM pg_catalog.pg_advisory_xact_lock(20261108, 500);

  SELECT min(q.page_number)
    INTO v_retry_page
  FROM private.crypto_assets_sync_requests AS q
  LEFT JOIN net._http_response AS h
    ON h.id = q.request_id
  WHERE h.id IS NULL
    AND q.queued_at < pg_catalog.now() - interval '2 minutes'
    AND NOT EXISTS (
      SELECT 1 FROM net.http_request_queue nq WHERE nq.id = q.request_id
    );

  DELETE FROM private.crypto_assets_sync_requests AS q
  WHERE q.queued_at < pg_catalog.now() - interval '2 minutes'
    AND NOT EXISTS (
      SELECT 1
      FROM net._http_response AS h
      WHERE h.id = q.request_id
    )
    AND NOT EXISTS (
      SELECT 1 FROM net.http_request_queue nq WHERE nq.id = q.request_id
    );

  IF v_retry_page IS NOT NULL THEN
    UPDATE private.crypto_assets_sync_state
       SET next_page = CASE WHEN next_page < v_retry_page THEN next_page ELSE v_retry_page END,
           scan_complete = false,
           updated_at = pg_catalog.now()
     WHERE singleton = true;
  END IF;
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.admin_review_market_listings()
 RETURNS TABLE(coingecko_id text, symbol text, name text, pair_symbol text, current_price_usd numeric, total_volume_usd numeric, market_cap_rank integer, metadata_updated_at timestamp with time zone, market_price numeric, price_source text, price_updated_at timestamp with time zone, price_age_seconds numeric, is_enabled boolean, is_eligible boolean, eligibility_reason text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  WITH rows AS (
    SELECT
      ca.coingecko_id,
      ca.symbol,
      ca.name,
      pg_catalog.upper(ca.symbol) || 'USDT' AS pair_symbol,
      ca.current_price_usd,
      ca.total_volume_usd,
      ca.market_cap_rank,
      ca.last_updated AS metadata_updated_at,
      mp.price AS market_price,
      mp.source AS price_source,
      mp.updated_at AS price_updated_at,
      CASE WHEN mp.updated_at IS NULL THEN NULL
           ELSE EXTRACT(EPOCH FROM (pg_catalog.now() - mp.updated_at)) END AS price_age_seconds,
      COALESCE(dp.is_enabled, false) AS is_enabled,
      ca.is_active,
      EXISTS (
        SELECT 1 FROM public.demo_trading_pairs AS other
        WHERE other.pair_symbol = pg_catalog.upper(ca.symbol) || 'USDT'
          AND other.base_coingecko_id <> ca.coingecko_id
      ) AS symbol_conflict
    FROM public.admin_market_listings AS l
    JOIN public.crypto_assets AS ca ON ca.coingecko_id = l.coingecko_id
    LEFT JOIN public.market_prices AS mp
      ON mp.symbol = pg_catalog.upper(ca.symbol) || 'USDT'
    LEFT JOIN public.demo_trading_pairs AS dp
      ON dp.base_coingecko_id = ca.coingecko_id
  )
  SELECT
    x.coingecko_id, x.symbol, x.name, x.pair_symbol,
    x.current_price_usd, x.total_volume_usd, x.market_cap_rank,
    x.metadata_updated_at, x.market_price, x.price_source,
    x.price_updated_at, x.price_age_seconds, x.is_enabled,
    (
      x.is_active IS TRUE
      AND x.symbol ~ '^[A-Za-z0-9]{2,15}$'
      AND pg_catalog.upper(x.symbol) <> 'USDT'
      AND x.current_price_usd > 0
      AND x.metadata_updated_at >= pg_catalog.now() - interval '24 hours'
      AND x.total_volume_usd >= 1000000
      AND (x.market_cap_rank IS NULL OR x.market_cap_rank <= 2000)
      AND x.market_price > 0
      AND x.price_source = 'CoinGecko'
      AND x.price_updated_at >= pg_catalog.now() - interval '2 minutes'
      AND NOT x.symbol_conflict
    ) AS is_eligible,
    CASE
      WHEN x.is_active IS NOT TRUE THEN 'ارز در کاتالوگ غیرفعال است'
      WHEN x.symbol !~ '^[A-Za-z0-9]{2,15}$' OR pg_catalog.upper(x.symbol) = 'USDT' THEN 'نماد ارز برای جفت USDT معتبر نیست'
      WHEN x.current_price_usd IS NULL OR x.current_price_usd <= 0 THEN 'قیمت مرجع معتبر نیست'
      WHEN x.metadata_updated_at IS NULL OR x.metadata_updated_at < pg_catalog.now() - interval '24 hours' THEN 'اطلاعات بازار ارز قدیمی‌تر از ۲۴ ساعت است'
      WHEN x.total_volume_usd IS NULL OR x.total_volume_usd < 1000000 THEN 'حجم معاملات ۲۴ساعته کمتر از یک میلیون دلار است'
      WHEN x.market_cap_rank IS NOT NULL AND x.market_cap_rank > 2000 THEN 'رتبه ارزش بازار خارج از محدوده مجاز است'
      WHEN x.market_price IS NULL OR x.market_price <= 0 THEN 'هنوز قیمت زنده برای این جفت‌ارز دریافت نشده است'
      WHEN x.price_source <> 'CoinGecko' THEN 'منبع قیمت تأیید نشده است'
      WHEN x.price_updated_at IS NULL OR x.price_updated_at < pg_catalog.now() - interval '2 minutes' THEN 'قیمت زنده قدیمی‌تر از دو دقیقه است'
      WHEN x.symbol_conflict THEN 'نماد این جفت‌ارز با دارایی دیگری تداخل دارد'
      ELSE 'آماده فعال‌سازی'
    END AS eligibility_reason
  FROM rows AS x
  WHERE auth.uid() IS NOT NULL
    AND private.is_super_admin()
  ORDER BY x.metadata_updated_at DESC NULLS LAST, x.symbol;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.admin_enable_market_pair(p_coingecko_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_admin uuid := auth.uid();
  v_asset public.crypto_assets%ROWTYPE;
  v_pair_symbol text;
  v_price numeric;
  v_price_source text;
  v_price_updated_at timestamptz;
  v_validation jsonb;
  v_rows integer;
BEGIN
  IF v_admin IS NULL OR NOT private.is_super_admin() THEN
    RAISE EXCEPTION 'Super administrator access required' USING errcode = '42501';
  END IF;
  IF p_coingecko_id IS NULL OR pg_catalog.length(pg_catalog.btrim(p_coingecko_id)) NOT BETWEEN 1 AND 128 THEN
    RAISE EXCEPTION 'Invalid CoinGecko asset id';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('digiarz-pair:' || p_coingecko_id));

  SELECT ca.* INTO v_asset
  FROM public.crypto_assets AS ca
  JOIN public.admin_market_listings AS l ON l.coingecko_id = ca.coingecko_id
  WHERE ca.coingecko_id = pg_catalog.btrim(p_coingecko_id)
  FOR SHARE OF ca;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Asset must first be added to the admin-curated market list';
  END IF;
  IF v_asset.is_active IS NOT TRUE
     OR v_asset.current_price_usd IS NULL OR v_asset.current_price_usd <= 0
     OR v_asset.last_updated IS NULL OR v_asset.last_updated < now() - interval '24 hours'
     OR v_asset.total_volume_usd IS NULL OR v_asset.total_volume_usd < 1000000
     OR (v_asset.market_cap_rank IS NOT NULL AND v_asset.market_cap_rank > 2000) THEN
    RAISE EXCEPTION 'Asset does not meet the current market-data and liquidity requirements';
  END IF;

  IF v_asset.symbol !~ '^[A-Za-z0-9]{2,15}$'
     OR pg_catalog.upper(v_asset.symbol) = 'USDT' THEN
    RAISE EXCEPTION 'Asset symbol is not valid for a USDT trading pair';
  END IF;
  v_pair_symbol := pg_catalog.upper(v_asset.symbol) || 'USDT';

  IF EXISTS (
    SELECT 1 FROM public.demo_trading_pairs AS dp
    WHERE dp.pair_symbol = v_pair_symbol
      AND dp.base_coingecko_id <> v_asset.coingecko_id
  ) THEN
    RAISE EXCEPTION 'Trading-pair symbol conflicts with another asset';
  END IF;

  SELECT mp.price, mp.source, mp.updated_at
  INTO v_price, v_price_source, v_price_updated_at
  FROM public.market_prices AS mp
  WHERE mp.symbol = v_pair_symbol
  FOR SHARE;

  IF NOT FOUND OR v_price IS NULL OR v_price <= 0
     OR v_price_source <> 'CoinGecko'
     OR v_price_updated_at < now() - interval '2 minutes' THEN
    RAISE EXCEPTION 'A fresh CoinGecko price is required before enabling this pair';
  END IF;

  v_validation := pg_catalog.jsonb_build_object(
    'coingecko_id', v_asset.coingecko_id,
    'symbol', v_asset.symbol,
    'pair_symbol', v_pair_symbol,
    'price_usd', v_price,
    'price_source', v_price_source,
    'price_updated_at', v_price_updated_at,
    'metadata_updated_at', v_asset.last_updated,
    'volume_24h_usd', v_asset.total_volume_usd,
    'market_cap_rank', v_asset.market_cap_rank,
    'minimum_volume_24h_usd', 1000000,
    'maximum_metadata_age_hours', 24,
    'maximum_price_age_minutes', 2
  );

  INSERT INTO public.demo_trading_pairs(
    pair_symbol, base_coingecko_id, quote_asset, is_enabled, created_at, updated_at
  )
  VALUES(v_pair_symbol, v_asset.coingecko_id, 'USDT', true, now(), now())
  ON CONFLICT (pair_symbol) DO UPDATE
    SET is_enabled = true, updated_at = now()
    WHERE public.demo_trading_pairs.base_coingecko_id = EXCLUDED.base_coingecko_id;

  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 1 THEN
    RAISE EXCEPTION 'Trading pair could not be enabled because of a concurrent symbol conflict';
  END IF;

  INSERT INTO private.market_pair_admin_audit(
    pair_symbol, coingecko_id, action, admin_user_id, reason, validation_snapshot
  )
  VALUES(v_pair_symbol, v_asset.coingecko_id, 'enabled', v_admin,
         'Admin-approved activation after server-side eligibility checks', v_validation);

  RETURN pg_catalog.jsonb_build_object(
    'success', true,
    'pair_symbol', v_pair_symbol,
    'coingecko_id', v_asset.coingecko_id,
    'price_usd', v_price,
    'status', 'enabled',
    'validation', v_validation
  );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.admin_disable_market_pair(p_coingecko_id text, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_admin uuid := auth.uid();
  v_pair public.demo_trading_pairs%ROWTYPE;
  v_cancelled integer := 0;
  v_released integer := 0;
BEGIN
  IF v_admin IS NULL OR NOT private.is_super_admin() THEN
    RAISE EXCEPTION 'Super administrator access required' USING errcode = '42501';
  END IF;
  IF p_coingecko_id IS NULL THEN
    RAISE EXCEPTION 'CoinGecko asset id is required';
  END IF;

  SELECT * INTO v_pair
  FROM public.demo_trading_pairs
  WHERE base_coingecko_id = pg_catalog.btrim(p_coingecko_id)
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Trading pair not found';
  END IF;

  -- Cancel all outstanding conditional exits first so the worker cannot
  -- execute a trigger after the pair has been disabled.
  UPDATE public.conditional_orders AS co
  SET status = 'cancelled',
      last_error = 'Pair disabled by administrator',
      updated_at = now()
  FROM public.orders AS o
  WHERE co.order_id = o.id
    AND o.symbol = v_pair.pair_symbol
    AND o.order_type = 'conditional'
    AND o.status IN ('pending','partially_filled')
    AND co.status = 'pending';

  UPDATE public.order_reservations AS r
  SET released_amount = r.reserved_amount - r.consumed_amount,
      status = CASE WHEN r.consumed_amount >= r.reserved_amount THEN 'consumed' ELSE 'released' END,
      updated_at = now()
  FROM public.orders AS o
  WHERE r.order_id = o.id
    AND o.symbol = v_pair.pair_symbol
    AND o.order_type IN ('limit','conditional')
    AND o.status IN ('pending','partially_filled')
    AND r.status = 'reserved';

  GET DIAGNOSTICS v_released = ROW_COUNT;

  UPDATE public.orders
  SET status = 'cancelled',
      remaining_amount = amount - filled_amount
  WHERE symbol = v_pair.pair_symbol
    AND order_type IN ('limit','conditional')
    AND status IN ('pending','partially_filled');

  GET DIAGNOSTICS v_cancelled = ROW_COUNT;

  UPDATE public.demo_trading_pairs
  SET is_enabled = false, updated_at = now()
  WHERE pair_symbol = v_pair.pair_symbol;

  INSERT INTO private.market_pair_admin_audit(
    pair_symbol, coingecko_id, action, admin_user_id, reason, validation_snapshot
  )
  VALUES(v_pair.pair_symbol, v_pair.base_coingecko_id, 'disabled', v_admin,
         pg_catalog.left(COALESCE(p_reason, 'Disabled by super administrator'), 500),
         pg_catalog.jsonb_build_object(
           'cancelled_open_orders', v_cancelled,
           'reservations_released', v_released
         ));

  RETURN pg_catalog.jsonb_build_object(
    'success', true,
    'pair_symbol', v_pair.pair_symbol,
    'status', 'disabled',
    'cancelled_open_orders', v_cancelled,
    'reservations_released', v_released
  );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION private.enforce_unique_admin_market_listing_symbol()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_symbol text;
BEGIN
  SELECT ca.symbol INTO v_symbol
  FROM public.crypto_assets ca
  WHERE ca.coingecko_id = NEW.coingecko_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Curated asset does not exist';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.admin_market_listings l
    JOIN public.crypto_assets other ON other.coingecko_id = l.coingecko_id
    WHERE l.coingecko_id <> NEW.coingecko_id
      AND pg_catalog.upper(other.symbol) = pg_catalog.upper(v_symbol)
  ) THEN
    RAISE EXCEPTION 'Another curated asset already uses this ticker';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.demo_trading_pairs dp
    WHERE dp.pair_symbol = pg_catalog.upper(v_symbol) || 'USDT'
      AND dp.base_coingecko_id <> NEW.coingecko_id
  ) THEN
    RAISE EXCEPTION 'Ticker conflicts with an existing demo trading pair';
  END IF;

  RETURN NEW;
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.request_market_price_refresh()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_last timestamptz;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING errcode = '42501';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = v_uid AND p.is_active IS TRUE
  ) THEN
    RAISE EXCEPTION 'Active account required' USING errcode = '42501';
  END IF;

  SELECT c.last_requested_at INTO v_last
  FROM private.market_price_refresh_control c
  WHERE c.id IS TRUE
  FOR UPDATE;

  IF v_last > now() - interval '30 seconds' THEN
    RAISE EXCEPTION 'Market refresh was requested recently; wait before trying again';
  END IF;

  UPDATE private.market_price_refresh_control
  SET last_requested_at = now()
  WHERE id IS TRUE;

  PERFORM public.refresh_market_prices();

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Market price refresh queued',
    'minimum_interval_seconds', 30
  );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.claim_admin_asset_refresh(p_coingecko_id text, p_admin_user_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_claimed boolean := false;
BEGIN
  IF p_admin_user_id IS NULL
     OR p_coingecko_id IS NULL
     OR pg_catalog.length(pg_catalog.btrim(p_coingecko_id)) NOT BETWEEN 1 AND 128 THEN
    RAISE EXCEPTION 'Invalid refresh request' USING errcode = '22023';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM private.admin_users a
    WHERE a.user_id = p_admin_user_id
      AND a.role = 'super_admin'
  ) THEN
    RAISE EXCEPTION 'Super administrator access required' USING errcode = '42501';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    742021,
    pg_catalog.hashtext(pg_catalog.btrim(p_coingecko_id))
  );

  INSERT INTO private.admin_asset_refresh_limits(
    coingecko_id, last_requested_at, requested_by
  )
  VALUES (pg_catalog.btrim(p_coingecko_id), pg_catalog.now(), p_admin_user_id)
  ON CONFLICT (coingecko_id) DO UPDATE
    SET last_requested_at = EXCLUDED.last_requested_at,
        requested_by = EXCLUDED.requested_by
    WHERE private.admin_asset_refresh_limits.last_requested_at
          <= pg_catalog.now() - interval '30 seconds'
  RETURNING true INTO v_claimed;

  IF NOT COALESCE(v_claimed, false) THEN
    RAISE EXCEPTION 'This asset was refreshed recently; wait 30 seconds'
      USING errcode = '55000';
  END IF;

  RETURN true;
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.admin_search_market_assets(p_search text, p_limit integer DEFAULT 20)
 RETURNS TABLE(coingecko_id text, symbol text, name text, image_url text, market_cap_rank integer, current_price_usd numeric, last_updated timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_search text := pg_catalog.btrim(COALESCE(p_search, ''));
BEGIN
  IF auth.uid() IS NULL OR NOT private.is_super_admin() THEN
    RAISE EXCEPTION 'Super administrator access required' USING errcode = '42501';
  END IF;
  IF pg_catalog.length(v_search) < 2 THEN
    RAISE EXCEPTION 'Search query must contain at least two characters';
  END IF;

  RETURN QUERY
  SELECT ca.coingecko_id, ca.symbol, ca.name, ca.image_url,
         ca.market_cap_rank, ca.current_price_usd, ca.last_updated
  FROM public.crypto_assets AS ca
  WHERE ca.is_active IS TRUE
    AND (
      ca.symbol ILIKE '%' || v_search || '%'
      OR ca.name ILIKE '%' || v_search || '%'
      OR ca.coingecko_id ILIKE '%' || v_search || '%'
    )
  ORDER BY ca.market_cap_rank ASC NULLS LAST
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 20), 1), 50);
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.admin_add_market_listing(p_coingecko_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_admin uuid := auth.uid();
  v_asset public.crypto_assets%ROWTYPE;
  v_pair_symbol text;
BEGIN
  IF v_admin IS NULL OR NOT private.is_super_admin() THEN
    RAISE EXCEPTION 'Super administrator access required' USING errcode = '42501';
  END IF;

  IF p_coingecko_id IS NULL OR length(btrim(p_coingecko_id)) NOT BETWEEN 1 AND 128 THEN
    RAISE EXCEPTION 'Invalid CoinGecko asset id';
  END IF;

  SELECT *
  INTO v_asset
  FROM public.crypto_assets
  WHERE coingecko_id = btrim(p_coingecko_id)
    AND is_active IS TRUE
    AND current_price_usd > 0
    AND last_updated >= now() - interval '24 hours';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Asset not found, inactive, or market data is stale';
  END IF;

  IF v_asset.symbol IS NULL OR v_asset.symbol !~ '^[A-Za-z0-9]{2,15}$'
     OR upper(v_asset.symbol) = 'USDT' THEN
    RAISE EXCEPTION 'Asset symbol is not valid for a USDT trading pair';
  END IF;

  v_pair_symbol := upper(v_asset.symbol) || 'USDT';

  IF EXISTS (
    SELECT 1
    FROM public.demo_trading_pairs
    WHERE pair_symbol = v_pair_symbol
      AND base_coingecko_id <> v_asset.coingecko_id
  ) THEN
    RAISE EXCEPTION 'Trading-pair symbol conflicts with another asset';
  END IF;

  -- An existing pair for this same CoinGecko asset is valid and must not
  -- prevent adding the asset to the admin-curated list. Pair creation or
  -- reactivation remains the responsibility of admin_enable_market_pair().
  INSERT INTO public.admin_market_listings(coingecko_id, added_by)
  VALUES (v_asset.coingecko_id, v_admin)
  ON CONFLICT (coingecko_id) DO NOTHING;

  RETURN jsonb_build_object(
    'success', true,
    'coingecko_id', v_asset.coingecko_id,
    'symbol', v_asset.symbol,
    'name', v_asset.name,
    'pair_symbol', v_pair_symbol,
    'pair_already_exists', EXISTS (
      SELECT 1
      FROM public.demo_trading_pairs
      WHERE pair_symbol = v_pair_symbol
        AND base_coingecko_id = v_asset.coingecko_id
    )
  );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.place_stop_limit_order(p_symbol text, p_side text, p_amount numeric, p_stop_price numeric, p_limit_price numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_symbol text := upper(btrim(p_symbol));
  v_side text := lower(btrim(p_side));
  v_base text;
  v_wallet numeric := 0;
  v_asset_balance numeric := 0;
  v_reserved numeric := 0;
  v_required numeric := 0;
  v_fee_rate numeric := 0;
  v_reserve_asset text;
  v_order_id uuid;
  v_conditional_id uuid;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT public.current_account_is_active() THEN RAISE EXCEPTION 'Account is inactive'; END IF;
  IF v_symbol IS NULL OR v_symbol !~ '^[A-Z0-9]{2,15}USDT$' THEN
    RAISE EXCEPTION 'Invalid trading symbol';
  END IF;
  IF v_side IS NULL OR v_side NOT IN ('buy','sell') THEN
    RAISE EXCEPTION 'Order side must be buy or sell';
  END IF;
  IF p_amount IS NULL OR p_amount <= 0 OR p_amount > 1000000 THEN
    RAISE EXCEPTION 'Invalid order amount';
  END IF;
  IF p_stop_price IS NULL OR p_stop_price <= 0
     OR p_limit_price IS NULL OR p_limit_price <= 0 THEN
    RAISE EXCEPTION 'Stop and limit prices must be positive';
  END IF;
  IF (v_side='buy' AND p_limit_price < p_stop_price)
     OR (v_side='sell' AND p_limit_price > p_stop_price) THEN
    RAISE EXCEPTION 'Invalid stop-limit price relationship';
  END IF;

  v_base := left(v_symbol,length(v_symbol)-4);
  IF v_base IS NULL OR v_base='' OR v_base='USDT' THEN
    RAISE EXCEPTION 'Invalid base asset';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.demo_trading_pairs p
    WHERE p.pair_symbol=v_symbol AND p.quote_asset='USDT' AND p.is_enabled IS TRUE
  ) THEN RAISE EXCEPTION 'Trading pair is not enabled'; END IF;

  -- Match the wallet-first lock order used by the existing trading RPCs.
  SELECT w.balance_usdt INTO v_wallet
  FROM public.wallets w WHERE w.user_id=v_uid FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'User wallet not found'; END IF;

  v_fee_rate := public.get_demo_trading_fee_rate('USDT','maker');
  IF v_side='buy' THEN
    v_reserve_asset := 'USDT';
    v_required := p_amount*p_limit_price*(1+v_fee_rate);
    SELECT COALESCE(sum(greatest(r.reserved_amount-r.consumed_amount-r.released_amount,0)),0)
      INTO v_reserved
    FROM public.order_reservations r
    WHERE r.user_id=v_uid AND r.asset='USDT' AND r.status='reserved';
    IF v_wallet-v_reserved < v_required THEN
      RAISE EXCEPTION 'Insufficient available USDT balance';
    END IF;
  ELSE
    v_reserve_asset := v_base;
    SELECT COALESCE(ab.balance,0) INTO v_asset_balance
    FROM public.asset_balances ab
    WHERE ab.user_id=v_uid AND ab.asset=v_base FOR UPDATE;
    IF NOT FOUND THEN v_asset_balance:=0; END IF;
    SELECT COALESCE(sum(greatest(r.reserved_amount-r.consumed_amount-r.released_amount,0)),0)
      INTO v_reserved
    FROM public.order_reservations r
    WHERE r.user_id=v_uid AND r.asset=v_base AND r.status='reserved';
    v_required := p_amount;
    IF v_asset_balance-v_reserved < v_required THEN
      RAISE EXCEPTION 'Insufficient available asset balance';
    END IF;
  END IF;

  INSERT INTO public.orders(
    user_id,symbol,side,order_type,amount,price,status,filled_amount,remaining_amount
  ) VALUES(v_uid,v_symbol,v_side,'conditional',p_amount,p_limit_price,'pending',0,p_amount)
  RETURNING id INTO v_order_id;

  INSERT INTO public.order_reservations(
    order_id,user_id,asset,reserved_amount,released_amount,consumed_amount,status
  ) VALUES(v_order_id,v_uid,v_reserve_asset,v_required,0,0,'reserved');

  INSERT INTO public.conditional_orders(
    order_id,user_id,symbol,side,order_kind,trigger_price,limit_price,amount
  ) VALUES(v_order_id,v_uid,v_symbol,v_side,'stop_limit',p_stop_price,p_limit_price,p_amount)
  RETURNING id INTO v_conditional_id;

  RETURN jsonb_build_object(
    'success',true,'conditional_order_id',v_conditional_id,'order_id',v_order_id,
    'symbol',v_symbol,'side',v_side,'order_kind','stop_limit',
    'stop_price',p_stop_price,'limit_price',p_limit_price,'amount',p_amount,
    'reserved_asset',v_reserve_asset,'reserved_amount',v_required,'status','pending'
  );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.cancel_stop_limit_order(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_cond public.conditional_orders%ROWTYPE;
  v_parent public.orders%ROWTYPE;
  v_child public.orders%ROWTYPE;
  v_res public.order_reservations%ROWTYPE;
  v_cancel_result jsonb;
  v_final_status text;
  v_rows integer;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;

  SELECT * INTO v_cond
  FROM public.conditional_orders
  WHERE order_id=p_order_id AND user_id=v_uid AND order_kind='stop_limit'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Stop-Limit order not found'; END IF;

  SELECT * INTO v_parent
  FROM public.orders
  WHERE id=p_order_id AND user_id=v_uid AND order_type='conditional'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Parent order not found'; END IF;

  IF v_cond.status='pending' THEN
    SELECT * INTO v_res
    FROM public.order_reservations
    WHERE order_id=p_order_id AND user_id=v_uid
    FOR UPDATE;
    IF NOT FOUND OR v_res.status<>'reserved'
       OR v_res.consumed_amount<0 OR v_res.released_amount<0
       OR v_res.consumed_amount+v_res.released_amount>v_res.reserved_amount THEN
      RAISE EXCEPTION 'Valid active reservation not found';
    END IF;

    UPDATE public.order_reservations
    SET released_amount=reserved_amount-consumed_amount,
        status=CASE WHEN consumed_amount>=reserved_amount THEN 'consumed' ELSE 'released' END,
        updated_at=now()
    WHERE id=v_res.id AND status='reserved';
    GET DIAGNOSTICS v_rows=ROW_COUNT;
    IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit reservation release failed'; END IF;

    UPDATE public.orders
    SET status='cancelled',remaining_amount=amount-filled_amount
    WHERE id=p_order_id AND user_id=v_uid AND status='pending';
    GET DIAGNOSTICS v_rows=ROW_COUNT;
    IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit parent cancellation failed'; END IF;

    UPDATE public.conditional_orders
    SET status='cancelled',updated_at=now()
    WHERE id=v_cond.id AND status='pending';
    GET DIAGNOSTICS v_rows=ROW_COUNT;
    IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit cancellation state update failed'; END IF;

    RETURN jsonb_build_object('success',true,'status','cancelled','order_id',p_order_id,
      'released_amount',v_res.reserved_amount-v_res.consumed_amount);
  END IF;

  IF v_cond.status<>'triggered' OR v_cond.execution_order_id IS NULL THEN
    RAISE EXCEPTION 'Stop-Limit order is no longer cancellable';
  END IF;

  SELECT * INTO v_child
  FROM public.orders
  WHERE id=v_cond.execution_order_id AND user_id=v_uid AND order_type='limit'
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Triggered limit order not found'; END IF;

  IF v_child.status IN ('pending','partially_filled') THEN
    v_cancel_result:=public.cancel_limit_order(v_child.id);
    SELECT * INTO v_child FROM public.orders WHERE id=v_child.id AND user_id=v_uid;
  END IF;

  v_final_status := CASE
    WHEN v_child.status='filled' THEN 'filled'
    WHEN v_child.status='rejected' THEN 'rejected'
    ELSE 'cancelled'
  END;

  UPDATE public.orders
  SET status=v_final_status,
      filled_amount=v_child.filled_amount,
      remaining_amount=v_child.remaining_amount
  WHERE id=p_order_id AND user_id=v_uid AND status='triggered';
  GET DIAGNOSTICS v_rows=ROW_COUNT;
  IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit parent state update failed'; END IF;

  UPDATE public.conditional_orders
  SET status=v_final_status,updated_at=now()
  WHERE id=v_cond.id AND status='triggered';
  GET DIAGNOSTICS v_rows=ROW_COUNT;
  IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit state update failed'; END IF;

  RETURN jsonb_build_object('success',true,'status',v_final_status,
    'order_id',p_order_id,'execution_order_id',v_child.id,
    'filled_amount',v_child.filled_amount,'remaining_amount',v_child.remaining_amount);
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.process_stop_limit_orders()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_cond record;
  v_res public.order_reservations%ROWTYPE;
  v_market_price numeric;
  v_result jsonb;
  v_child_id uuid;
  v_attempt integer;
  v_processed integer:=0;
  v_triggered integer:=0;
  v_synced integer:=0;
  v_rejected integer:=0;
  v_skipped integer:=0;
  v_rows integer;
BEGIN
  IF NOT pg_catalog.pg_try_advisory_xact_lock(739201128) THEN
    RETURN jsonb_build_object('success',true,'message','Another Stop-Limit cycle is running','processed',0);
  END IF;

  -- Keep the parent order in sync with its child Limit order after triggering.
  FOR v_cond IN
    SELECT c.id,c.order_id,c.user_id,c.execution_order_id,
           child.status AS child_status,child.filled_amount AS child_filled,
           child.remaining_amount AS child_remaining
    FROM public.conditional_orders c
    JOIN public.orders parent ON parent.id=c.order_id AND parent.user_id=c.user_id
    JOIN public.orders child ON child.id=c.execution_order_id AND child.user_id=c.user_id
    WHERE c.order_kind='stop_limit' AND c.status='triggered'
    ORDER BY c.updated_at
    FOR UPDATE OF c,parent SKIP LOCKED
  LOOP
    IF v_cond.child_status IN ('filled','cancelled','rejected') THEN
      UPDATE public.orders
      SET status=v_cond.child_status,
          filled_amount=v_cond.child_filled,
          remaining_amount=v_cond.child_remaining
      WHERE id=v_cond.order_id AND user_id=v_cond.user_id AND status='triggered';
      UPDATE public.conditional_orders
      SET status=v_cond.child_status,updated_at=now()
      WHERE id=v_cond.id AND status='triggered';
    ELSE
      UPDATE public.orders
      SET filled_amount=v_cond.child_filled,
          remaining_amount=v_cond.child_remaining
      WHERE id=v_cond.order_id AND user_id=v_cond.user_id AND status='triggered';
    END IF;
    v_synced:=v_synced+1;
  END LOOP;

  FOR v_cond IN
    SELECT c.id,c.order_id,c.user_id,c.symbol,c.side,c.trigger_price,c.limit_price,c.amount
    FROM public.conditional_orders c
    JOIN public.orders o ON o.id=c.order_id AND o.user_id=c.user_id
    JOIN public.profiles p ON p.id=c.user_id AND p.is_active IS TRUE
    WHERE c.order_kind='stop_limit' AND c.status='pending'
      AND o.status='pending' AND o.order_type='conditional'
    ORDER BY c.created_at
    FOR UPDATE OF c,o SKIP LOCKED
  LOOP
    IF v_cond.symbol IS NULL OR v_cond.symbol !~ '^[A-Z0-9]{2,15}USDT$'
       OR v_cond.side NOT IN ('buy','sell')
       OR v_cond.amount IS NULL OR v_cond.amount<=0
       OR v_cond.trigger_price IS NULL OR v_cond.trigger_price<=0
       OR v_cond.limit_price IS NULL OR v_cond.limit_price<=0
       OR (v_cond.side='buy' AND v_cond.limit_price<v_cond.trigger_price)
       OR (v_cond.side='sell' AND v_cond.limit_price>v_cond.trigger_price) THEN
      v_skipped:=v_skipped+1;
      CONTINUE;
    END IF;

    SELECT mp.price INTO v_market_price
    FROM public.market_prices mp
    WHERE mp.symbol=v_cond.symbol
      AND mp.updated_at>=now()-interval '1 minute'
    FOR SHARE;
    IF NOT FOUND OR v_market_price IS NULL OR v_market_price<=0 THEN
      v_skipped:=v_skipped+1;
      CONTINUE;
    END IF;

    IF (v_cond.side='buy' AND v_market_price<v_cond.trigger_price)
       OR (v_cond.side='sell' AND v_market_price>v_cond.trigger_price) THEN
      v_skipped:=v_skipped+1;
      CONTINUE;
    END IF;

    SELECT * INTO v_res
    FROM public.order_reservations r
    WHERE r.order_id=v_cond.order_id AND r.user_id=v_cond.user_id
    FOR UPDATE;
    IF NOT FOUND OR v_res.status<>'reserved'
       OR v_res.reserved_amount<=0 OR v_res.consumed_amount<0
       OR v_res.released_amount<0
       OR v_res.consumed_amount+v_res.released_amount>v_res.reserved_amount
       OR (v_cond.side='buy' AND v_res.asset<>'USDT')
       OR (v_cond.side='sell' AND v_res.asset<>left(v_cond.symbol,length(v_cond.symbol)-4)) THEN
      UPDATE public.conditional_orders
      SET attempt_count=attempt_count+1,
          last_error='Reservation validation failed; manual review required',
          updated_at=now()
      WHERE id=v_cond.id
      RETURNING attempt_count INTO v_attempt;

      IF v_attempt>=10 THEN
        -- Fail closed: stop retrying, but never release an invalid reservation.
        -- An operator must reconcile ownership and arithmetic before recovery.
        UPDATE public.orders
        SET status='rejected',remaining_amount=amount-filled_amount
        WHERE id=v_cond.order_id AND user_id=v_cond.user_id AND status='pending';

        UPDATE public.conditional_orders
        SET status='rejected',updated_at=now()
        WHERE id=v_cond.id AND status='pending';

        v_rejected:=v_rejected+1;
      ELSE
        v_skipped:=v_skipped+1;
      END IF;
      CONTINUE;
    END IF;

    BEGIN
      -- Release the trigger-stage reservation and create a fresh Limit reservation
      -- atomically. If placing the child order fails, the subtransaction restores it.
      UPDATE public.order_reservations
      SET released_amount=reserved_amount-consumed_amount,
          status='released',updated_at=now()
      WHERE id=v_res.id AND status='reserved';

      PERFORM pg_catalog.set_config('request.jwt.claim.sub',v_cond.user_id::text,true);
      PERFORM pg_catalog.set_config('request.jwt.claims',
        pg_catalog.jsonb_build_object('sub',v_cond.user_id::text,'role','authenticated')::text,true);

      v_result:=public.place_limit_order(v_cond.symbol,v_cond.side,v_cond.amount,v_cond.limit_price);
      IF COALESCE((v_result->>'success')::boolean,false) IS NOT TRUE THEN
        RAISE EXCEPTION 'Limit engine did not confirm Stop-Limit trigger';
      END IF;
      v_child_id:=(v_result->>'order_id')::uuid;
      IF v_child_id IS NULL THEN RAISE EXCEPTION 'Stop-Limit child order id missing'; END IF;

      UPDATE public.orders
      SET status='triggered',filled_amount=0,remaining_amount=amount
      WHERE id=v_cond.order_id AND user_id=v_cond.user_id AND status='pending';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit parent order update failed'; END IF;

      UPDATE public.conditional_orders
      SET status='triggered',execution_order_id=v_child_id,
          triggered_at=now(),last_error=NULL,updated_at=now()
      WHERE id=v_cond.id AND status='pending';
      GET DIAGNOSTICS v_rows=ROW_COUNT;
      IF v_rows<>1 THEN RAISE EXCEPTION 'Stop-Limit trigger state update failed'; END IF;

      PERFORM pg_catalog.set_config('request.jwt.claim.sub','',true);
      PERFORM pg_catalog.set_config('request.jwt.claims','',true);
      v_processed:=v_processed+1;
      v_triggered:=v_triggered+1;
    EXCEPTION WHEN OTHERS THEN
      PERFORM pg_catalog.set_config('request.jwt.claim.sub','',true);
      PERFORM pg_catalog.set_config('request.jwt.claims','',true);
      UPDATE public.conditional_orders
      SET attempt_count=attempt_count+1,last_error=left(SQLERRM,500),updated_at=now()
      WHERE id=v_cond.id
      RETURNING attempt_count INTO v_attempt;

      IF v_attempt>=10 THEN
        SELECT * INTO v_res
        FROM public.order_reservations
        WHERE order_id=v_cond.order_id AND user_id=v_cond.user_id
        FOR UPDATE;
        IF FOUND AND v_res.status='reserved'
           AND v_res.consumed_amount>=0
           AND v_res.consumed_amount+v_res.released_amount<=v_res.reserved_amount THEN
          UPDATE public.order_reservations
          SET released_amount=reserved_amount-consumed_amount,
              status='released',updated_at=now()
          WHERE id=v_res.id;
        END IF;
        UPDATE public.orders
        SET status='rejected',remaining_amount=amount-filled_amount
        WHERE id=v_cond.order_id AND user_id=v_cond.user_id AND status='pending';
        UPDATE public.conditional_orders
        SET status='rejected',updated_at=now()
        WHERE id=v_cond.id AND status='pending';
        v_rejected:=v_rejected+1;
      ELSE
        v_skipped:=v_skipped+1;
      END IF;
    END;
  END LOOP;

  RETURN jsonb_build_object('success',true,'processed',v_processed,
    'triggered',v_triggered,'synced',v_synced,'rejected',v_rejected,'skipped',v_skipped);
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.request_iran_exchange_asset_sync()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  n integer := 0;
  rid bigint;
begin
  DELETE FROM public.exchange_asset_sync_requests q
  WHERE q.processed_at IS NULL
    AND q.requested_at < now() - interval '30 minutes'
    AND NOT EXISTS (SELECT 1 FROM net.http_request_queue nq WHERE nq.id = q.request_id)
    AND NOT EXISTS (SELECT 1 FROM net._http_response h WHERE h.id = q.request_id);

  IF EXISTS (
    SELECT 1 FROM public.exchange_asset_sync_requests q
    WHERE q.processed_at IS NULL
  ) THEN
    RETURN 0;
  END IF;

  select net.http_get('https://apiv2.nobitex.ir/v2/options','{}'::jsonb,'{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,15000) into rid;
  insert into public.exchange_asset_sync_requests(request_id,exchange) values(rid,'nobitex') on conflict do nothing; n:=n+1;
  select net.http_get('https://api.wallex.ir/v1/markets','{}'::jsonb,'{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,15000) into rid;
  insert into public.exchange_asset_sync_requests(request_id,exchange) values(rid,'wallex') on conflict do nothing; n:=n+1;
  select net.http_get('https://api-web.tabdeal.org/r/plots/currencies/dynamic-info/','{}'::jsonb,'{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,15000) into rid;
  insert into public.exchange_asset_sync_requests(request_id,exchange) values(rid,'tabdeal') on conflict do nothing; n:=n+1;
  select net.http_get('https://api.ompfinex.com/v2/market','{}'::jsonb,'{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,15000) into rid;
  insert into public.exchange_asset_sync_requests(request_id,exchange) values(rid,'ompfinex') on conflict do nothing; n:=n+1;
  select net.http_get('https://api.exir.io/v2/ticker/all','{}'::jsonb,'{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,15000) into rid;
  insert into public.exchange_asset_sync_requests(request_id,exchange) values(rid,'exir') on conflict do nothing; n:=n+1;
  select net.http_get('https://api.abantether.ir/api/v2/manager/coins','{}'::jsonb,'{"Accept-Encoding":"identity","Accept":"application/json"}'::jsonb,15000) into rid;
  insert into public.exchange_asset_sync_requests(request_id,exchange) values(rid,'abantether') on conflict do nothing; n:=n+1;

  select net.http_post(
    'https://kifpool.me/api/graphql',
    '{"operationName":"headerCoins","variables":{"search":"","offset":0,"limit":2000},"extensions":{"persistedQuery":{"version":1,"sha256Hash":"bb149e99c1d2da2ca162085286128da78a9bd3936198e47e28028e20961f6f3c"}}}'::jsonb,
    '{}'::jsonb,
    '{"Content-Type":"application/json","Accept":"application/json","Origin":"https://kifpool.me","Referer":"https://kifpool.me/markets","Accept-Encoding":"identity"}'::jsonb,
    15000
  ) into rid;
  insert into public.exchange_asset_sync_requests(request_id,exchange) values(rid,'kifpool') on conflict do nothing; n:=n+1;
  return n;
end;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.request_bit24_exchange_sync()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p integer; rid bigint; n integer:=0;
begin
 DELETE FROM public.bit24_exchange_sync_requests q
 WHERE q.processed_at IS NULL
   AND q.requested_at < now() - interval '30 minutes'
   AND NOT EXISTS (SELECT 1 FROM net.http_request_queue nq WHERE nq.id = q.request_id)
   AND NOT EXISTS (SELECT 1 FROM net._http_response h WHERE h.id = q.request_id);

 IF EXISTS (
   SELECT 1 FROM public.bit24_exchange_sync_requests q
   WHERE q.processed_at IS NULL
 ) THEN
   RETURN 0;
 END IF;

 for p in 1..4 loop
  select net.http_get('https://pro.bit24.cash/api/v3/markets?page='||p||'&per_page=100') into rid;
  insert into public.bit24_exchange_sync_requests(request_id) values(rid) on conflict do nothing;
  n:=n+1;
 end loop;
 return n;
end; $function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.process_iran_exchange_asset_sync()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_ingested integer := 0; v_processed integer := 0;
begin
 with resp as (
  select q.exchange,q.request_id,private.try_parse_jsonb(r.content) j,r.status_code,r.error_msg
  from public.exchange_asset_sync_requests q join net._http_response r on r.id=q.request_id
  where q.processed_at is null and r.status_code=200 and r.content is not null and private.try_parse_jsonb(r.content) is not null
 ), rows as (
  select 'nobitex'::text exchange,upper(x->>'coin') market_symbol,upper(x->>'coin') base_symbol,null::text quote_symbol,x->>'name' asset_name,'https://apiv2.nobitex.ir/v2/options'::text source_url,x source_payload,true is_active
  from resp r cross join lateral jsonb_array_elements(r.j->'coins') x where r.exchange='nobitex' and x->>'coin' is not null
  union all
  select 'wallex',e.key,upper(e.value->>'baseAsset'),upper(e.value->>'quoteAsset'),coalesce(e.value->>'enBaseAsset',e.value->>'faBaseAsset'),'https://api.wallex.ir/v1/markets',e.value,true
  from resp r cross join lateral jsonb_each(r.j->'result'->'symbols') e where r.exchange='wallex'
  union all
  select 'tabdeal',upper(e.key||'_'||q.key),upper(e.key),upper(q.key),e.key,'https://api-web.tabdeal.org/r/plots/currencies/dynamic-info/',q.value,true
  from resp r cross join lateral jsonb_each(r.j->'currencies') e cross join lateral jsonb_each(e.value) q where r.exchange='tabdeal'
  union all
  select 'ompfinex',upper(x->>'symbol'),upper(x->>'baseCurrencyId'),upper(x->>'quoteCurrencyId'),null::text,'https://api.ompfinex.com/v2/market',x,coalesce(x->>'status'='LISTED',true)
  from resp r cross join lateral jsonb_array_elements(r.j->'data') x where r.exchange='ompfinex' and x->>'baseCurrencyId' is not null
  union all
  select 'exir',upper(e.key),upper(split_part(e.key,'-',1)),upper(split_part(e.key,'-',2)),split_part(e.key,'-',1),'https://api.exir.io/v2/ticker/all',e.value,true
  from resp r cross join lateral jsonb_each(r.j) e where r.exchange='exir' and position('-' in e.key)>0
  union all
  select 'abantether',upper(x->>'symbol'),upper(x->>'symbol'),null::text,x->>'name','https://api.abantether.ir/api/v2/manager/coins',x,coalesce((x->>'is_active')::boolean,true)
  from resp r cross join lateral jsonb_array_elements(r.j->'data') x where r.exchange='abantether' and x->>'coin_type'='COIN'
  union all
  select 'kifpool',upper(x->>'symbol'),upper(x->>'symbol'),'IRT'::text,coalesce(x->>'name',x->>'title'),'https://kifpool.me/api/graphql',x,true
  from resp r cross join lateral jsonb_array_elements(r.j->'data'->'coinList'->'coins') x
  where r.exchange='kifpool' and r.j->'errors' is null and coalesce(x->>'symbol','') ~ '^[A-Za-z][A-Za-z0-9]{0,19}$'
 )
 insert into public.exchange_asset_observations(exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active,last_seen_at)
 select d.exchange,d.market_symbol,d.base_symbol,d.quote_symbol,d.asset_name,d.source_url,d.source_payload,d.is_active,now()
 from (
  select distinct on (exchange,market_symbol) exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active
  from rows where market_symbol is not null and base_symbol is not null
  order by exchange,market_symbol,(asset_name is not null) desc
 ) d
 on conflict(exchange,market_symbol) do update set base_symbol=excluded.base_symbol,quote_symbol=excluded.quote_symbol,
 asset_name=coalesce(excluded.asset_name,public.exchange_asset_observations.asset_name),source_payload=excluded.source_payload,is_active=excluded.is_active,last_seen_at=now()
 WHERE public.exchange_asset_observations.base_symbol IS DISTINCT FROM EXCLUDED.base_symbol
    OR public.exchange_asset_observations.quote_symbol IS DISTINCT FROM EXCLUDED.quote_symbol
    OR public.exchange_asset_observations.asset_name IS DISTINCT FROM COALESCE(EXCLUDED.asset_name,public.exchange_asset_observations.asset_name)
    OR public.exchange_asset_observations.source_payload IS DISTINCT FROM EXCLUDED.source_payload
    OR public.exchange_asset_observations.is_active IS DISTINCT FROM EXCLUDED.is_active
    OR public.exchange_asset_observations.last_seen_at IS NULL
    OR public.exchange_asset_observations.last_seen_at < now() - interval '30 minutes';
 get diagnostics v_ingested=row_count;
 update public.exchange_asset_sync_requests q set processed_at=now(),http_status=r.status_code,error_message=case when r.status_code=200 and private.try_parse_jsonb(r.content) is null then 'Invalid JSON response; skipped safely and will retry on next scheduled sync' else left(r.error_msg,500) end
 from net._http_response r where r.id=q.request_id and q.processed_at is null;
 get diagnostics v_processed=row_count;
 with kifpool_exact as (
  select o.id,ca.coingecko_id
  from public.exchange_asset_observations o join public.crypto_assets ca
   on ca.is_active is true
   and upper(ca.symbol)=upper(o.base_symbol)
   and (
    (
     ca.coingecko_id=o.source_payload->>'nameId'
     and (
      regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      or exists (
       select 1
       from (values
        ('adex','adex','heyaura'),
        ('crypto-com-chain','cryptocomcoin','cronos'),
        ('elrond-erd-2','elrond','multiversx'),
        ('blockstack','blockstack','stacks'),
        ('the-open-network','gram','gramprevtoncoin'),
        ('frax','frax','legacyfraxdollar'),
        ('kishu-inu','kishu','kishuinu'),
        ('centrifuge','centrifuge','centrifugeold'),
        ('jupiter','jupiter','jupiterproject'),
        ('apriori','apriori','capricorn'),
        ('avantis','avantis','veranta'),
        ('assemble-protocol','assembleprotocol','assembleai'),
        ('certik','certik','shentu'),
        ('everdome','everdome','humainweb3'),
        ('ankr','ankr','ankrnetwork'),
        ('band-protocol','bandprotocol','band'),
        ('binancecoin','binancecoin','bnb'),
        ('superfarm','superfarm','superverse'),
        ('busy-dao','busydao','busy'),
        ('dtec-token','dtec','dtectoken'),
        ('dusk-network','dusknetwork','dusk'),
        ('farcana','farcana','farlabs'),
        ('ftx-token','ftxtoken','ftx'),
        ('gme','gmeonsol','gme'),
        ('gamee','gmee','gamee'),
        ('stepn','stepn','gmt'),
        ('mx-token','mxtoken','mx'),
        ('nodecoin','nodecoin','nodepay'),
        ('near','near','nearprotocol'),
        ('apenft','apenft','ainft'),
        ('noot-noot','noot','nootnoot'),
        ('origin-protocol','originprotocol','origintoken'),
        ('ondo-finance','ondofinance','ondo'),
        ('subsquid','subsquid','sqd'),
        ('tokocrypto','tokotoken','tokocrypto'),
        ('usd-coin','usdcoin','usdc'),
        ('vapor-wallet','vaporwallet','vaporfund'),
        ('zignaly','zignaly','zigfinance'),
        ('0x','0x','0xprotocol')
       ) as aliases(coingecko_id,legacy_name,current_name)
       where aliases.coingecko_id=ca.coingecko_id
        and aliases.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
        and aliases.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      )
     )
    )
    or exists (
     select 1
     from (values
      ('arpa-chain','arpa','arpachain','arpa')
     ) as legacy_ids(source_id,coingecko_id,legacy_name,current_name)
     where legacy_ids.source_id=o.source_payload->>'nameId'
      and legacy_ids.coingecko_id=ca.coingecko_id
      and legacy_ids.legacy_name=regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')
      and legacy_ids.current_name=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
    )
   )
  where o.exchange='kifpool' and o.is_active is true and o.asset_name is not null and nullif(o.source_payload->>'nameId','') is not null
 ), ordinary_candidates as (
  select o.id,ca.coingecko_id,count(ca.coingecko_id) over(partition by o.id) candidate_count
  from public.exchange_asset_observations o join public.crypto_assets ca on upper(ca.symbol)=upper(o.base_symbol) and ca.is_active is true
  where o.is_active is true and o.asset_name is not null
   and (o.exchange<>'kifpool' or not exists(select 1 from kifpool_exact k where k.id=o.id))
   and (
    (
     o.exchange='kifpool'
     and exists (
      select 1 from public.crypto_assets exact_ca
      where upper(exact_ca.symbol)=upper(o.base_symbol) and exact_ca.is_active is true
       and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(exact_ca.name),'[^a-z0-9]','','g')
     )
     and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
    )
    or (
     not (
      o.exchange='kifpool'
      and exists (
       select 1 from public.crypto_assets exact_ca
       where upper(exact_ca.symbol)=upper(o.base_symbol) and exact_ca.is_active is true
        and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(exact_ca.name),'[^a-z0-9]','','g')
      )
     )
     and (
      regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
      or (length(regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g'))>=5 and length(regexp_replace(lower(ca.name),'[^a-z0-9]','','g'))>=5
       and (regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(ca.name),'[^a-z0-9]','','g')||'%'
        or regexp_replace(lower(ca.name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')||'%'))
     )
    )
   )
 ), all_candidates as (
  select id,coingecko_id,1::bigint candidate_count from kifpool_exact
  union all select id,coingecko_id,candidate_count from ordinary_candidates
 ), chosen as (
  select id,min(coingecko_id) filter(where candidate_count=1) coingecko_id,max(candidate_count) candidate_count
  from all_candidates group by id
 )
 update public.exchange_asset_observations o set coingecko_id=c.coingecko_id,
  match_status=case when c.candidate_count=1 then 'matched' when c.candidate_count>1 then 'ambiguous' else 'pending' end
 from chosen c where o.id=c.id
  and (
    o.coingecko_id IS DISTINCT FROM c.coingecko_id
    OR o.match_status IS DISTINCT FROM CASE
      WHEN c.candidate_count=1 THEN 'matched'
      WHEN c.candidate_count>1 THEN 'ambiguous'
      ELSE 'pending'
    END
  );
 update public.exchange_asset_observations o set coingecko_id=null,match_status='unmatched'
 where o.is_active is true and o.asset_name is not null
  and not exists(select 1 from public.crypto_assets ca where upper(ca.symbol)=upper(o.base_symbol) and ca.is_active is true)
  and not (o.exchange='kifpool' and exists(
   select 1 from public.crypto_assets ca
   where ca.coingecko_id=o.source_payload->>'nameId' and ca.is_active is true
    and regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
  ))
  and (o.coingecko_id IS NOT NULL OR o.match_status IS DISTINCT FROM 'unmatched');
 return jsonb_build_object('processed_requests',v_processed,'upserted_rows',v_ingested);
end;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.admin_exchange_asset_sync_report()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare result jsonb;
begin
  if not private.is_current_user_super_admin() then
    raise exception 'دسترسی مدیر ارشد لازم است' using errcode = '42501';
  end if;

  select jsonb_build_object(
    'summary', jsonb_build_object(
      'observations', (select count(*) from public.exchange_asset_observations),
      'exchanges', (select count(distinct exchange) from public.exchange_asset_observations where is_active),
      'symbols', (select count(distinct base_symbol) from public.exchange_asset_observations where is_active),
      'matched', (select count(*) from public.exchange_asset_observations where is_active and match_status='matched'),
      'ambiguous', (select count(*) from public.exchange_asset_observations where is_active and match_status='ambiguous'),
      'pending', (select count(*) from public.exchange_asset_observations where is_active and match_status='pending'),
      'unmatched', (select count(*) from public.exchange_asset_observations where is_active and match_status='unmatched'),
      'listed', (select count(*) from public.admin_market_listings)
    ),
    'sources', (
      select coalesce(jsonb_agg(to_jsonb(s) order by s.exchange), '[]'::jsonb)
      from (
        select e.exchange,
          coalesce(o.active_markets,0) as active_markets,
          o.last_seen_at,
          r.last_requested_at,
          r.last_processed_at,
          r.http_status,
          r.error_message
        from (values ('nobitex'),('wallex'),('tabdeal'),('ompfinex'),('exir'),('abantether'),('bit24')) e(exchange)
        left join lateral (
          select count(*) filter(where is_active) as active_markets, max(last_seen_at) as last_seen_at
          from public.exchange_asset_observations x where x.exchange=e.exchange
        ) o on true
        left join lateral (
          select max(requested_at) as last_requested_at, max(processed_at) as last_processed_at,
            (array_agg(http_status order by requested_at desc))[1] as http_status,
            (array_agg(error_message order by requested_at desc))[1] as error_message
          from (
            select requested_at, processed_at, http_status, error_message
            from public.exchange_asset_sync_requests where exchange=e.exchange
            union all
            select requested_at, processed_at, http_status, error_message
            from public.bit24_exchange_sync_requests where e.exchange='bit24'
          ) z
        ) r on true
      ) s
    ),
    'issues', (
      select coalesce(jsonb_agg(to_jsonb(i) order by i.exchange, i.base_symbol), '[]'::jsonb)
      from (
        select exchange, base_symbol, asset_name, market_symbol, match_status, coingecko_id, last_seen_at
        from public.exchange_asset_observations
        where is_active and match_status in ('ambiguous','pending','unmatched')
        order by case match_status when 'ambiguous' then 1 when 'pending' then 2 else 3 end, last_seen_at desc
        limit 100
      ) i
    )
  ) into result;
  return result;
end;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.admin_request_exchange_asset_sync()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare n_main integer; n_bit24 integer;
begin
  if not private.is_current_user_super_admin() then
    raise exception 'دسترسی مدیر ارشد لازم است' using errcode = '42501';
  end if;
  n_main := public.request_iran_exchange_asset_sync();
  n_bit24 := public.request_bit24_exchange_sync();
  return jsonb_build_object('requested_main', n_main, 'requested_bit24', n_bit24, 'requested_at', now());
end;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.process_bit24_exchange_sync()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare n integer:=0; p integer:=0;
begin
 with resp as (
  select q.request_id,r.content::jsonb j from public.bit24_exchange_sync_requests q
  join net._http_response r on r.id=q.request_id
  where q.processed_at is null and r.status_code=200 and r.content is not null
 ), rows as (
  select upper(replace(x->>'market_name','/','_')) market_symbol,
   upper(x->'base_coin'->>'symbol') base_symbol,
   upper(x->'quote_coin'->>'symbol') quote_symbol,
   x->'base_coin'->>'name' asset_name,x
  from resp r cross join lateral jsonb_array_elements(r.j->'data'->'results') x
  where x->'base_coin'->>'symbol' is not null and x->>'market_name' is not null
 )
 insert into public.exchange_asset_observations(exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active,last_seen_at)
 select 'bit24',market_symbol,base_symbol,quote_symbol,asset_name,'https://pro.bit24.cash/api/v3/markets',x,true,now()
 from rows
 on conflict(exchange,market_symbol) do update set base_symbol=excluded.base_symbol,quote_symbol=excluded.quote_symbol,
 asset_name=coalesce(excluded.asset_name,public.exchange_asset_observations.asset_name),
 source_payload=excluded.source_payload,is_active=excluded.is_active,last_seen_at=now()
 WHERE public.exchange_asset_observations.base_symbol IS DISTINCT FROM EXCLUDED.base_symbol
    OR public.exchange_asset_observations.quote_symbol IS DISTINCT FROM EXCLUDED.quote_symbol
    OR public.exchange_asset_observations.asset_name IS DISTINCT FROM COALESCE(EXCLUDED.asset_name,public.exchange_asset_observations.asset_name)
    OR public.exchange_asset_observations.source_payload IS DISTINCT FROM EXCLUDED.source_payload
    OR public.exchange_asset_observations.is_active IS DISTINCT FROM EXCLUDED.is_active
    OR public.exchange_asset_observations.last_seen_at IS NULL
    OR public.exchange_asset_observations.last_seen_at < now() - interval '30 minutes';
 get diagnostics n=row_count;
 update public.bit24_exchange_sync_requests q set processed_at=now(),http_status=r.status_code,error_message=left(r.error_msg,500)
 from net._http_response r where r.id=q.request_id and q.processed_at is null;
 get diagnostics p=row_count;
 with candidates as (
  select o.id,ca.coingecko_id,count(ca.coingecko_id) over(partition by o.id) candidate_count
  from public.exchange_asset_observations o join public.crypto_assets ca on upper(ca.symbol)=upper(o.base_symbol) and ca.is_active is true
  where o.exchange='bit24' and o.is_active is true and o.asset_name is not null and (
   regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')=regexp_replace(lower(ca.name),'[^a-z0-9]','','g')
   or (length(regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g'))>=5 and length(regexp_replace(lower(ca.name),'[^a-z0-9]','','g'))>=5
   and (regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(ca.name),'[^a-z0-9]','','g')||'%'
   or regexp_replace(lower(ca.name),'[^a-z0-9]','','g') like '%'||regexp_replace(lower(o.asset_name),'[^a-z0-9]','','g')||'%'))
  )
 ), chosen as (select id,min(coingecko_id) filter(where candidate_count=1) coingecko_id,max(candidate_count) candidate_count from candidates group by id)
 update public.exchange_asset_observations o set coingecko_id=c.coingecko_id,
 match_status=case when c.candidate_count=1 then 'matched' when c.candidate_count>1 then 'ambiguous' else 'pending' end
 from chosen c where o.id=c.id
 and (
  o.coingecko_id IS DISTINCT FROM c.coingecko_id
  OR o.match_status IS DISTINCT FROM CASE
   WHEN c.candidate_count=1 THEN 'matched'
   WHEN c.candidate_count>1 THEN 'ambiguous'
   ELSE 'pending'
  END
 );
 update public.exchange_asset_observations o set coingecko_id=null,match_status='unmatched'
 where o.exchange='bit24' and o.is_active is true and o.asset_name is not null
 and not exists(select 1 from public.crypto_assets ca where upper(ca.symbol)=upper(o.base_symbol) and ca.is_active is true)
 and (o.coingecko_id is not null or o.match_status is distinct from 'unmatched');
 return jsonb_build_object('processed_requests',p,'upserted_rows',n);
end; $function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION private.auto_list_verified_exchange_asset()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.match_status='matched'
    and new.is_active is true
    and new.coingecko_id is not null
    and (
      tg_op='INSERT'
      or old.match_status is distinct from new.match_status
      or old.coingecko_id is distinct from new.coingecko_id
      or old.is_active is distinct from new.is_active
    )
 then
  insert into public.admin_market_listings(coingecko_id,added_by)
  select ca.coingecko_id,null::uuid from public.crypto_assets ca
  where ca.coingecko_id=new.coingecko_id and ca.is_active is true
    and ca.current_price_usd>0 and ca.last_updated>=now()-interval '24 hours'
    and (select count(*) from public.crypto_assets c2 where c2.is_active is true and upper(c2.symbol)=upper(ca.symbol))=1
    and not exists(select 1 from public.admin_market_listings l join public.crypto_assets c2 using(coingecko_id) where upper(c2.symbol)=upper(ca.symbol) and l.coingecko_id<>ca.coingecko_id)
    and not exists(select 1 from public.demo_trading_pairs dp where dp.pair_symbol=upper(ca.symbol)||'USDT' and dp.base_coingecko_id<>ca.coingecko_id)
  on conflict(coingecko_id) do nothing;
 end if;
 return new;
end;
$function$;

-- source owner: postgres; SECURITY DEFINER=false
CREATE OR REPLACE FUNCTION private.try_parse_jsonb(p_content text)
 RETURNS jsonb
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
BEGIN
  RETURN p_content::jsonb;
EXCEPTION WHEN others THEN
  RETURN NULL;
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION private.request_market_price_overflow()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_overflow_ids text[];
  v_total integer;
  v_offset integer;
  v_end integer;
  v_ids text;
  v_request_id bigint;
  v_requests integer := 0;
BEGIN
  -- Keep overflow scheduling separate from the primary price-refresh lock.
  IF NOT pg_catalog.pg_try_advisory_xact_lock(742019, 14) THEN
    RETURN 0;
  END IF;

  IF EXISTS (SELECT 1 FROM private.market_price_sync_requests)
     OR EXISTS (
       SELECT 1 FROM net.http_request_queue q
       WHERE q.url LIKE 'https://api.coingecko.com/api/v3/simple/price%'
     ) THEN
    RETURN 0;
  END IF;

  -- The primary refresh request already asks for the first 515 sorted IDs.
  -- Fetch every remaining ID in batches below CoinGecko's documented limit.
  SELECT ARRAY(
    SELECT all_ids.coingecko_id
    FROM (
      SELECT DISTINCT ids.coingecko_id
      FROM (
        SELECT dp.base_coingecko_id AS coingecko_id
        FROM public.demo_trading_pairs AS dp
        WHERE dp.is_enabled IS TRUE
        UNION
        SELECT ca.coingecko_id
        FROM public.admin_market_listings AS l
        JOIN public.crypto_assets AS ca ON ca.coingecko_id = l.coingecko_id
        WHERE ca.is_active IS TRUE
      ) AS ids
      WHERE ids.coingecko_id ~ '^[a-z0-9-]+$'
    ) AS all_ids
    ORDER BY all_ids.coingecko_id
    OFFSET 515
  )
  INTO v_overflow_ids;

  v_total := COALESCE(pg_catalog.array_length(v_overflow_ids, 1), 0);
  IF v_total = 0 THEN
    RETURN 0;
  END IF;

  FOR v_offset IN 1..v_total BY 500 LOOP
    v_end := LEAST(v_offset + 499, v_total);
    v_ids := pg_catalog.array_to_string(v_overflow_ids[v_offset:v_end], ',');

    v_request_id := net.http_get(
      url := 'https://api.coingecko.com/api/v3/simple/price?ids='
        || v_ids || '&vs_currencies=usd',
      timeout_milliseconds := 20000
    );

    INSERT INTO private.market_price_sync_requests(request_id)
    VALUES (v_request_id)
    ON CONFLICT DO NOTHING;

    v_requests := v_requests + 1;
  END LOOP;

  RETURN v_requests;
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.get_exchange_discovered_market_assets()
 RETURNS TABLE(symbol text, name text, current_price_usd numeric, last_updated timestamp with time zone, exchange_sources text, exchange_count integer, observed_at timestamp with time zone, match_status text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  WITH active_observations AS (
    SELECT upper(o.base_symbol) AS symbol,
           nullif(btrim(o.asset_name), '') AS asset_name,
           o.exchange, o.last_seen_at, o.match_status
    FROM public.exchange_asset_observations AS o
    WHERE o.is_active IS TRUE
      AND o.base_symbol ~ '^[A-Z0-9]{2,20}$'
      AND o.last_seen_at >= pg_catalog.now() - interval '48 hours'
      AND o.match_status IN ('pending', 'ambiguous', 'unmatched')
      AND coalesce(o.asset_name, '') !~* '(stock|equity|shares|xstock|tokenized)'
      AND NOT EXISTS (
        SELECT 1
        FROM public.admin_market_listings AS l
        JOIN public.crypto_assets AS ca ON ca.coingecko_id = l.coingecko_id
        WHERE upper(ca.symbol) = upper(o.base_symbol)
      )
      AND NOT EXISTS (
        SELECT 1
        FROM public.demo_trading_pairs AS dp
        JOIN public.crypto_assets AS ca ON ca.coingecko_id = dp.base_coingecko_id
        WHERE upper(ca.symbol) = upper(o.base_symbol)
          AND dp.is_enabled IS TRUE
      )
  ),
  grouped AS (
    SELECT symbol,
           (array_agg(asset_name ORDER BY last_seen_at DESC)
             FILTER (WHERE asset_name IS NOT NULL))[1] AS name,
           array_to_string(array_agg(DISTINCT exchange ORDER BY exchange), ', ') AS exchange_sources,
           count(DISTINCT exchange)::integer AS exchange_count,
           max(last_seen_at) AS observed_at,
           CASE WHEN bool_or(match_status = 'ambiguous') THEN 'ambiguous' ELSE 'unmatched' END AS match_status
    FROM active_observations
    GROUP BY symbol
  )
  SELECT g.symbol,
         coalesce(g.name, g.symbol) AS name,
         mp.price AS current_price_usd,
         mp.updated_at AS last_updated,
         g.exchange_sources,
         g.exchange_count,
         g.observed_at,
         g.match_status
  FROM grouped AS g
  LEFT JOIN public.market_prices AS mp
    ON mp.symbol = g.symbol || 'USDT'
   AND mp.price > 0
   AND mp.updated_at >= pg_catalog.now() - interval '2 minutes'
  ORDER BY g.observed_at DESC, g.symbol;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION private.auto_activate_verified_exchange_pairs()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_inserted integer := 0;
BEGIN
  WITH eligible AS (
    SELECT
      ca.coingecko_id,
      pg_catalog.upper(ca.symbol) || 'USDT' AS pair_symbol
    FROM public.crypto_assets AS ca
    JOIN public.admin_market_listings AS l
      ON l.coingecko_id = ca.coingecko_id
    JOIN public.market_prices AS mp
      ON mp.symbol = pg_catalog.upper(ca.symbol) || 'USDT'
    WHERE ca.is_active IS TRUE
      AND ca.symbol ~ '^[A-Za-z0-9]{2,15}$'
      AND pg_catalog.upper(ca.symbol) <> 'USDT'
      AND ca.current_price_usd > 0
      AND ca.last_updated >= pg_catalog.now() - interval '24 hours'
      AND ca.total_volume_usd >= 1000000
      AND (ca.market_cap_rank IS NULL OR ca.market_cap_rank <= 2000)
      AND mp.price > 0
      AND mp.source = 'CoinGecko'
      AND mp.updated_at >= pg_catalog.now() - interval '2 minutes'
      AND EXISTS (
        SELECT 1
        FROM public.exchange_asset_observations AS o
        WHERE o.coingecko_id = ca.coingecko_id
          AND o.match_status = 'matched'
          AND o.is_active IS TRUE
          AND o.last_seen_at >= pg_catalog.now() - interval '48 hours'
      )
      AND (
        SELECT pg_catalog.count(*)
        FROM public.crypto_assets AS other
        WHERE other.is_active IS TRUE
          AND pg_catalog.upper(other.symbol) = pg_catalog.upper(ca.symbol)
      ) = 1
      AND NOT EXISTS (
        SELECT 1
        FROM public.demo_trading_pairs AS conflict
        WHERE conflict.pair_symbol = pg_catalog.upper(ca.symbol) || 'USDT'
          AND conflict.base_coingecko_id <> ca.coingecko_id
      )
  )
  INSERT INTO public.demo_trading_pairs(
    pair_symbol, base_coingecko_id, quote_asset, is_enabled, created_at, updated_at
  )
  SELECT pair_symbol, coingecko_id, 'USDT', true, pg_catalog.now(), pg_catalog.now()
  FROM eligible
  ON CONFLICT (pair_symbol) DO NOTHING;

  GET DIAGNOSTICS v_inserted = ROW_COUNT;

  RETURN pg_catalog.jsonb_build_object(
    'success', true,
    'activated_pairs', v_inserted,
    'checked_at', pg_catalog.now(),
    'policy', 'automatic_verified_exchange_listing'
  );
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.refresh_market_prices()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  r record;
  v_map record;
  v_ticker jsonb;
  v_symbol text;
  v_price numeric;
  v_ids text;
  v_request_id bigint;
BEGIN
  IF pg_catalog.pg_try_advisory_xact_lock(742019, 13) IS NOT TRUE THEN
    RETURN;
  END IF;

  FOR r IN
    SELECT q.request_id,q.provider,h.status_code,h.content,h.timed_out,h.error_msg
    FROM private.market_price_sync_requests q
    JOIN net._http_response h ON h.id=q.request_id
  LOOP
    IF r.status_code=200 AND COALESCE(r.timed_out,false)=false AND r.content IS NOT NULL THEN
      BEGIN
        IF r.provider='CoinGecko' THEN
          FOR v_map IN
            SELECT dp.pair_symbol AS symbol,dp.base_coingecko_id AS coingecko_id
            FROM public.demo_trading_pairs dp WHERE dp.is_enabled IS TRUE
            UNION
            SELECT pg_catalog.upper(ca.symbol)||'USDT',ca.coingecko_id
            FROM public.admin_market_listings l
            JOIN public.crypto_assets ca ON ca.coingecko_id=l.coingecko_id
            WHERE ca.is_active IS TRUE
          LOOP
            v_price:=NULLIF((r.content::jsonb->v_map.coingecko_id->>'usd'),'')::numeric;
            IF v_price>0 THEN
              INSERT INTO public.market_prices(symbol,price,source,updated_at)
              VALUES(v_map.symbol,v_price,'CoinGecko',now())
              ON CONFLICT(symbol) DO UPDATE SET price=EXCLUDED.price,source=EXCLUDED.source,updated_at=EXCLUDED.updated_at;
            END IF;
          END LOOP;

        ELSIF r.provider='KuCoin' AND r.content::jsonb->>'code'='200000' THEN
          FOR v_ticker IN SELECT value FROM jsonb_array_elements(r.content::jsonb->'data'->'ticker')
          LOOP
            v_symbol:=replace(v_ticker->>'symbol','-','');
            v_price:=NULLIF(v_ticker->>'last','')::numeric;
            IF v_symbol ~ '^[A-Z0-9]{2,24}USDT$' AND v_price>0
              AND EXISTS(SELECT 1 FROM public.demo_trading_pairs dp WHERE dp.is_enabled IS TRUE AND dp.pair_symbol=v_symbol) THEN
              INSERT INTO public.market_prices(symbol,price,source,updated_at)
              VALUES(v_symbol,v_price,'KuCoin',now())
              ON CONFLICT(symbol) DO UPDATE SET price=EXCLUDED.price,source=EXCLUDED.source,updated_at=EXCLUDED.updated_at;
            END IF;
          END LOOP;

        ELSIF r.provider='Gate.io' AND jsonb_typeof(r.content::jsonb)='array' THEN
          FOR v_ticker IN SELECT value FROM jsonb_array_elements(r.content::jsonb)
          LOOP
            v_symbol:=replace(v_ticker->>'currency_pair','_','');
            v_price:=NULLIF(v_ticker->>'last','')::numeric;
            IF v_symbol ~ '^[A-Z0-9]{2,24}USDT$' AND v_price>0
              AND EXISTS(SELECT 1 FROM public.demo_trading_pairs dp WHERE dp.is_enabled IS TRUE AND dp.pair_symbol=v_symbol) THEN
              INSERT INTO public.market_prices(symbol,price,source,updated_at)
              VALUES(v_symbol,v_price,'Gate.io',now())
              ON CONFLICT(symbol) DO UPDATE SET price=EXCLUDED.price,source=EXCLUDED.source,updated_at=EXCLUDED.updated_at;
            END IF;
          END LOOP;
        END IF;
      EXCEPTION WHEN OTHERS THEN
        RAISE WARNING 'Market-price response processing failed for provider %: %',r.provider,SQLERRM;
      END;
    ELSE
      RAISE WARNING 'Market-price request failed for provider %. Status: %, Error: %',r.provider,r.status_code,r.error_msg;
    END IF;
    DELETE FROM private.market_price_sync_requests WHERE request_id=r.request_id;
  END LOOP;

  DELETE FROM private.market_price_sync_requests q
  WHERE q.queued_at < now() - interval '30 minutes'
    AND NOT EXISTS (SELECT 1 FROM net.http_request_queue nq WHERE nq.id = q.request_id)
    AND NOT EXISTS (SELECT 1 FROM net._http_response h WHERE h.id = q.request_id);

  -- Back-pressure: do not enqueue another provider batch while earlier
  -- market-price requests remain queued or tracked. This also catches
  -- orphaned queue entries created by the previous stale-row cleanup.
  IF EXISTS (
      SELECT 1 FROM net.http_request_queue nq
      WHERE nq.url LIKE 'https://api.coingecko.com/api/v3/simple/price%'
         OR nq.url = 'https://api.kucoin.com/api/v1/market/allTickers'
         OR nq.url = 'https://api.gateio.ws/api/v4/spot/tickers'
  ) OR EXISTS (
      SELECT 1 FROM private.market_price_sync_requests
  ) THEN
      RETURN;
  END IF;

  -- The overflow cron fetches all remaining IDs after this first stable batch.
  SELECT pg_catalog.string_agg(x.coingecko_id,',' ORDER BY x.coingecko_id) INTO v_ids
  FROM (
    SELECT ids.coingecko_id
    FROM (
      SELECT dp.base_coingecko_id AS coingecko_id FROM public.demo_trading_pairs dp WHERE dp.is_enabled IS TRUE
      UNION
      SELECT ca.coingecko_id FROM public.admin_market_listings l
      JOIN public.crypto_assets ca ON ca.coingecko_id=l.coingecko_id WHERE ca.is_active IS TRUE
    ) ids
    WHERE ids.coingecko_id ~ '^[a-z0-9-]+$'
    ORDER BY ids.coingecko_id
    LIMIT 515
  ) x;

  IF v_ids IS NOT NULL AND v_ids<>'' THEN
    v_request_id:=net.http_get(url:='https://api.coingecko.com/api/v3/simple/price?ids='||v_ids||'&vs_currencies=usd',timeout_milliseconds:=20000);
    INSERT INTO private.market_price_sync_requests(request_id,provider) VALUES(v_request_id,'CoinGecko') ON CONFLICT(request_id) DO NOTHING;
  END IF;

  v_request_id:=net.http_get(url:='https://api.kucoin.com/api/v1/market/allTickers',timeout_milliseconds:=15000);
  INSERT INTO private.market_price_sync_requests(request_id,provider) VALUES(v_request_id,'KuCoin') ON CONFLICT(request_id) DO NOTHING;

  v_request_id:=net.http_get(url:='https://api.gateio.ws/api/v4/spot/tickers',timeout_milliseconds:=15000);
  INSERT INTO private.market_price_sync_requests(request_id,provider) VALUES(v_request_id,'Gate.io') ON CONFLICT(request_id) DO NOTHING;
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.refresh_market_fx_rate()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
    r RECORD;
    v_item JSONB;
    v_price NUMERIC;
    v_updated TIMESTAMPTZ;
    v_request_id BIGINT;
BEGIN
    -- پردازش پاسخ‌های دریافت‌شده
    FOR r IN
        SELECT
            q.request_id,
            resp.status_code,
            resp.timed_out,
            resp.error_msg,
            resp.content
        FROM private.market_fx_sync_requests q
        JOIN net._http_response resp
          ON resp.id = q.request_id
        WHERE q.processed_at IS NULL
    LOOP
        BEGIN
            IF r.status_code = 200
               AND r.timed_out = FALSE
               AND r.error_msg IS NULL
               AND r.content IS NOT NULL
            THEN
                v_item := (r.content::JSONB)->'item';

                IF v_item->>'id' = 'usd'
                   AND v_item->>'unit' = 'IRT'
                   AND v_item->>'stale' = 'false'
                   AND NULLIF(v_item->>'price', '') IS NOT NULL
                   AND NULLIF(v_item->>'updated_utc', '') IS NOT NULL
                THEN
                    v_price := (v_item->>'price')::NUMERIC;

                    v_updated :=
                        (v_item->>'updated_utc')::TIMESTAMP
                        AT TIME ZONE 'UTC';

                    IF v_price > 0
                       AND v_updated <= NOW() + INTERVAL '2 minutes'
                       AND v_updated >= NOW() - INTERVAL '20 minutes'
                    THEN
                        INSERT INTO public.market_fx_rates (
                            symbol,
                            price_toman,
                            source,
                            updated_at,
                            source_updated_at,
                            is_stale
                        )
                        VALUES (
                            'USD_IRT',
                            v_price,
                            'NerkhAra',
                            NOW(),
                            v_updated,
                            FALSE
                        )
                        ON CONFLICT (symbol)
                        DO UPDATE SET
                            price_toman = EXCLUDED.price_toman,
                            source = EXCLUDED.source,
                            updated_at = NOW(),
                            source_updated_at = EXCLUDED.source_updated_at,
                            is_stale = FALSE
                        WHERE
                            public.market_fx_rates.source_updated_at IS NULL
                            OR EXCLUDED.source_updated_at >=
                               public.market_fx_rates.source_updated_at;
                    END IF;
                END IF;
            END IF;

            UPDATE private.market_fx_sync_requests
            SET processed_at = NOW()
            WHERE request_id = r.request_id;

        EXCEPTION WHEN OTHERS THEN
            UPDATE private.market_fx_sync_requests
            SET processed_at = NOW()
            WHERE request_id = r.request_id;
        END;
    END LOOP;

    -- Retry only when a request has genuinely disappeared from
    -- both pg_net tables; never orphan a request that is still queued.
    DELETE FROM private.market_fx_sync_requests q
    WHERE q.processed_at IS NULL
      AND q.queued_at < NOW() - INTERVAL '30 minutes'
      AND NOT EXISTS (SELECT 1 FROM net.http_request_queue nq WHERE nq.id = q.request_id)
      AND NOT EXISTS (SELECT 1 FROM net._http_response h WHERE h.id = q.request_id);

    -- اگر نرخ بیش از ۲۰ دقیقه قدیمی شد، آن را کهنه علامت بزن
    UPDATE public.market_fx_rates
    SET is_stale = TRUE
    WHERE symbol = 'USD_IRT'
      AND source_updated_at < NOW() - INTERVAL '20 minutes';

    -- ارسال درخواست جدید هر ۱۰ دقیقه
    IF NOT EXISTS (
        SELECT 1
        FROM private.market_fx_sync_state
        WHERE id = TRUE
          AND last_requested_at > NOW() - INTERVAL '10 minutes'
    )
    AND NOT EXISTS (
        SELECT 1 FROM private.market_fx_sync_requests q
        WHERE q.processed_at IS NULL
    )
    THEN
        v_request_id := net.http_get(
            url := 'https://nerkhara.com/api/v1/latest/usd.json',
            timeout_milliseconds := 10000
        );

        INSERT INTO private.market_fx_sync_requests (request_id)
        VALUES (v_request_id)
        ON CONFLICT (request_id) DO NOTHING;

        UPDATE private.market_fx_sync_state
        SET last_requested_at = NOW()
        WHERE id = TRUE;
    END IF;
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.record_toman_market_price_history(p_rows jsonb, p_recorded_at timestamp with time zone)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_recorded_at timestamptz := COALESCE(p_recorded_at, pg_catalog.clock_timestamp());
  v_key record;
  v_inserted integer := 0;
BEGIN
  IF p_rows IS NULL OR pg_catalog.jsonb_typeof(p_rows) <> 'array' THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'p_rows must be a JSON array';
  END IF;

  IF pg_catalog.jsonb_array_length(p_rows) > 5000 THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'p_rows exceeds the 5000-row limit';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_catalog.jsonb_to_recordset(p_rows) AS r(
      exchange text,
      asset_symbol text,
      price_toman numeric,
      bid_toman numeric,
      ask_toman numeric,
      change_24h_pct numeric,
      volume_24h_toman numeric
    )
    WHERE r.exchange IS NULL
       OR pg_catalog.lower(pg_catalog.btrim(r.exchange)) NOT IN (
         'nobitex', 'wallex', 'bit24', 'kifpool', 'iran_market', 'bitpin',
         'ramzinex', 'tabdeal', 'ompfinex', 'exir', 'balinex',
         'abantether', 'okex', 'tetherland'
       )
       OR r.asset_symbol IS NULL
       OR pg_catalog.upper(pg_catalog.btrim(r.asset_symbol)) !~ '^[A-Z0-9]{2,20}$'
       OR r.price_toman IS NULL
       OR r.price_toman <= 0
       OR r.price_toman::text IN ('NaN', 'Infinity', '-Infinity')
       OR (r.bid_toman IS NOT NULL AND (
         r.bid_toman <= 0 OR r.bid_toman::text IN ('NaN', 'Infinity', '-Infinity')
       ))
       OR (r.ask_toman IS NOT NULL AND (
         r.ask_toman <= 0 OR r.ask_toman::text IN ('NaN', 'Infinity', '-Infinity')
       ))
       OR (r.change_24h_pct IS NOT NULL AND
         r.change_24h_pct::text IN ('NaN', 'Infinity', '-Infinity'))
       OR (r.volume_24h_toman IS NOT NULL AND (
         r.volume_24h_toman < 0 OR r.volume_24h_toman::text IN ('NaN', 'Infinity', '-Infinity')
       ))
  ) THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'p_rows contains an invalid market-history row';
  END IF;

  FOR v_key IN
    SELECT DISTINCT
      pg_catalog.lower(pg_catalog.btrim(r.exchange)) AS exchange,
      pg_catalog.upper(pg_catalog.btrim(r.asset_symbol)) AS asset_symbol
    FROM pg_catalog.jsonb_to_recordset(p_rows) AS r(exchange text, asset_symbol text)
    ORDER BY 1, 2
  LOOP
    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended(
        'digiarz:toman-history:' || v_key.exchange || ':' || v_key.asset_symbol,
        0
      )
    );
  END LOOP;

  WITH input_rows AS (
    SELECT
      pg_catalog.lower(pg_catalog.btrim(r.exchange)) AS exchange,
      pg_catalog.upper(pg_catalog.btrim(r.asset_symbol)) AS asset_symbol,
      r.price_toman,
      r.bid_toman,
      r.ask_toman,
      r.change_24h_pct,
      r.volume_24h_toman,
      r.asset_name_fa,
      r.asset_name_en,
      item.ordinality
    FROM pg_catalog.jsonb_array_elements(p_rows) WITH ORDINALITY AS item(value, ordinality)
    CROSS JOIN LATERAL pg_catalog.jsonb_to_record(item.value) AS r(
      exchange text,
      asset_symbol text,
      price_toman numeric,
      bid_toman numeric,
      ask_toman numeric,
      change_24h_pct numeric,
      volume_24h_toman numeric,
      asset_name_fa text,
      asset_name_en text
    )
  ),
  deduped AS (
    SELECT DISTINCT ON (exchange, asset_symbol)
      exchange, asset_symbol, price_toman, bid_toman, ask_toman,
      change_24h_pct, volume_24h_toman, asset_name_fa, asset_name_en
    FROM input_rows
    ORDER BY exchange, asset_symbol, ordinality
  )
  INSERT INTO public.market_toman_price_history (
    exchange, asset_symbol, price_toman, bid_toman, ask_toman,
    change_24h_pct, volume_24h_toman, asset_name_fa, asset_name_en, recorded_at
  )
  SELECT
    candidate.exchange, candidate.asset_symbol, candidate.price_toman,
    candidate.bid_toman, candidate.ask_toman, candidate.change_24h_pct,
    candidate.volume_24h_toman, candidate.asset_name_fa, candidate.asset_name_en,
    v_recorded_at
  FROM deduped AS candidate
  WHERE NOT EXISTS (
    SELECT 1
    FROM public.market_toman_price_history AS existing
    WHERE existing.exchange = candidate.exchange
      AND existing.asset_symbol = candidate.asset_symbol
      AND existing.recorded_at >= v_recorded_at - INTERVAL '6 hours'
  );

  GET DIAGNOSTICS v_inserted = ROW_COUNT;
  RETURN v_inserted;
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.try_acquire_toman_market_refresh_lease(p_lease_token uuid, p_lease_seconds integer DEFAULT 120)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_acquired boolean := false;
BEGIN
  IF p_lease_token IS NULL
     OR p_lease_seconds IS NULL
     OR p_lease_seconds < 30
     OR p_lease_seconds > 300 THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'Invalid refresh lease arguments';
  END IF;

  INSERT INTO public.toman_market_refresh_lease (
    singleton, lease_token, lease_until, acquired_at
  )
  VALUES (
    true, p_lease_token,
    pg_catalog.clock_timestamp() + pg_catalog.make_interval(secs => p_lease_seconds),
    pg_catalog.clock_timestamp()
  )
  ON CONFLICT (singleton) DO UPDATE
    SET lease_token = EXCLUDED.lease_token,
        lease_until = EXCLUDED.lease_until,
        acquired_at = EXCLUDED.acquired_at
    WHERE public.toman_market_refresh_lease.lease_until <= pg_catalog.clock_timestamp()
  RETURNING true INTO v_acquired;

  RETURN COALESCE(v_acquired, false);
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.release_toman_market_refresh_lease(p_lease_token uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_released boolean := false;
BEGIN
  IF p_lease_token IS NULL THEN
    RETURN false;
  END IF;

  DELETE FROM public.toman_market_refresh_lease
  WHERE singleton = true
    AND lease_token = p_lease_token
  RETURNING true INTO v_released;

  RETURN COALESCE(v_released, false);
END;
$function$;

-- source owner: postgres; SECURITY DEFINER=true
CREATE OR REPLACE FUNCTION public.is_toman_refresh_scheduler_token_valid(p_token text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT coalesce(
    p_token IS NOT NULL
    AND pg_catalog.length(p_token) >= 64
    AND EXISTS (
      SELECT 1
      FROM private.toman_refresh_scheduler_credentials c
      WHERE c.singleton IS TRUE
        AND c.token_sha256 = extensions.digest(p_token,'sha256')
    ),
    false
  );
$function$;

-- source owner: postgres
CREATE OR REPLACE VIEW "public"."market_prices_with_toman" WITH (security_invoker=true) AS
SELECT p.symbol,
    p.price AS price_usd,
    round(p.price * fx.price_toman, 0) AS price_toman,
    fx.price_toman AS usd_rate_toman,
    p.source,
    p.updated_at,
    fx.updated_at AS fx_updated_at,
    fx.is_stale AS fx_is_stale
   FROM market_prices p
     CROSS JOIN market_fx_rates fx
  WHERE fx.symbol = 'USD_IRT'::text;

-- source owner: postgres
CREATE OR REPLACE VIEW "public"."market_toman_performance" WITH (security_invoker=true) AS
WITH latest AS (
         SELECT DISTINCT ON (p.exchange, p.asset_symbol) p.exchange,
            p.asset_symbol,
            p.price_toman,
            p.bid_toman,
            p.ask_toman,
            p.high_24h_toman,
            p.low_24h_toman,
            p.change_24h_pct,
            p.volume_24h_toman,
            p.fetched_at,
            p.asset_name_fa,
            p.asset_name_en
           FROM market_toman_prices p
          WHERE p.quote_currency = 'TOMAN'::text
          ORDER BY p.exchange, p.asset_symbol, p.fetched_at DESC
        )
 SELECT l.exchange,
    l.asset_symbol,
    l.price_toman,
    l.bid_toman,
    l.ask_toman,
    l.high_24h_toman,
    l.low_24h_toman,
    l.change_24h_pct,
    l.volume_24h_toman,
    l.fetched_at,
        CASE
            WHEN l.exchange = 'iran_market'::text AND l.fetched_at >= (now() - '00:45:00'::interval) THEN false
            WHEN l.exchange <> 'iran_market'::text AND l.fetched_at >= (now() - '00:05:00'::interval) THEN false
            ELSE true
        END AS is_stale,
        CASE
            WHEN h7.price_toman > 0::numeric THEN round((l.price_toman / h7.price_toman - 1::numeric) * 100::numeric, 4)
            ELSE NULL::numeric
        END AS return_7d_pct,
        CASE
            WHEN h30.price_toman > 0::numeric THEN round((l.price_toman / h30.price_toman - 1::numeric) * 100::numeric, 4)
            ELSE NULL::numeric
        END AS return_30d_pct,
        CASE
            WHEN h90.price_toman > 0::numeric THEN round((l.price_toman / h90.price_toman - 1::numeric) * 100::numeric, 4)
            ELSE NULL::numeric
        END AS return_90d_pct,
        CASE
            WHEN h365.price_toman > 0::numeric THEN round((l.price_toman / h365.price_toman - 1::numeric) * 100::numeric, 4)
            ELSE NULL::numeric
        END AS return_365d_pct,
    l.asset_name_fa,
    l.asset_name_en
   FROM latest l
     LEFT JOIN LATERAL ( SELECT h.price_toman
           FROM market_toman_price_history h
          WHERE h.exchange = l.exchange AND h.asset_symbol = l.asset_symbol AND h.recorded_at <= (l.fetched_at - '7 days'::interval)
          ORDER BY h.recorded_at DESC
         LIMIT 1) h7 ON true
     LEFT JOIN LATERAL ( SELECT h.price_toman
           FROM market_toman_price_history h
          WHERE h.exchange = l.exchange AND h.asset_symbol = l.asset_symbol AND h.recorded_at <= (l.fetched_at - '30 days'::interval)
          ORDER BY h.recorded_at DESC
         LIMIT 1) h30 ON true
     LEFT JOIN LATERAL ( SELECT h.price_toman
           FROM market_toman_price_history h
          WHERE h.exchange = l.exchange AND h.asset_symbol = l.asset_symbol AND h.recorded_at <= (l.fetched_at - '90 days'::interval)
          ORDER BY h.recorded_at DESC
         LIMIT 1) h90 ON true
     LEFT JOIN LATERAL ( SELECT h.price_toman
           FROM market_toman_price_history h
          WHERE h.exchange = l.exchange AND h.asset_symbol = l.asset_symbol AND h.recorded_at <= (l.fetched_at - '365 days'::interval)
          ORDER BY h.recorded_at DESC
         LIMIT 1) h365 ON true;

CREATE POLICY "View own profile" ON "public"."profiles" FOR SELECT TO PUBLIC USING ((auth.uid() = id));

CREATE POLICY "Authenticated users can view market prices" ON "public"."market_prices" FOR SELECT TO "authenticated" USING (true);

CREATE POLICY "Allow public read FX rates" ON "public"."market_fx_rates" FOR SELECT TO "anon", "authenticated" USING (true);

CREATE POLICY "Authenticated users can read Toman market prices" ON "public"."market_toman_prices" FOR SELECT TO "authenticated" USING (true);

CREATE POLICY "Authenticated users can read Toman market history" ON "public"."market_toman_price_history" FOR SELECT TO "authenticated" USING (true);

CREATE POLICY "crypto_assets_public_read" ON "public"."crypto_assets" FOR SELECT TO "anon", "authenticated" USING (true);

CREATE POLICY "Users can view own order reservations" ON "public"."order_reservations" FOR SELECT TO "authenticated" USING ((auth.uid() = user_id));

CREATE POLICY "market_prices_anon_public_read" ON "public"."market_prices" FOR SELECT TO "anon" USING (true);

CREATE POLICY "demo_trading_pairs_public_read" ON "public"."demo_trading_pairs" FOR SELECT TO "anon", "authenticated" USING (true);

CREATE POLICY "Users can view own asset balances" ON "public"."asset_balances" FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active()));

CREATE POLICY "View own orders" ON "public"."orders" FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active()));

CREATE POLICY "View own trades" ON "public"."trades" FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active()));

CREATE POLICY "View own transactions" ON "public"."transactions" FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active()));

CREATE POLICY "View own wallet" ON "public"."wallets" FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active()));

CREATE POLICY "Public can read coin reviews" ON "public"."coin_reviews" FOR SELECT TO "anon", "authenticated" USING (true);

CREATE POLICY "Users can create own coin reviews" ON "public"."coin_reviews" FOR INSERT TO "authenticated" WITH CHECK (((auth.uid() = user_id) AND current_account_is_active()));

CREATE POLICY "Users can update own coin reviews" ON "public"."coin_reviews" FOR UPDATE TO "authenticated" USING (((auth.uid() = user_id) AND current_account_is_active())) WITH CHECK (((auth.uid() = user_id) AND current_account_is_active()));

CREATE POLICY "Users can delete own coin reviews" ON "public"."coin_reviews" FOR DELETE TO "authenticated" USING ((auth.uid() = user_id));

CREATE POLICY "Users can report coin reviews" ON "public"."coin_review_reports" FOR INSERT TO "authenticated" WITH CHECK (((auth.uid() = reporter_user_id) AND current_account_is_active()));

CREATE POLICY "conditional_orders_select_own" ON "public"."conditional_orders" FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id));

CREATE POLICY "admin_market_listings_public_read" ON "public"."admin_market_listings" FOR SELECT TO "anon", "authenticated" USING (true);

ALTER TABLE "private"."admin_asset_refresh_limits" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "private"."admin_users" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "private"."admin_wallet_adjustments" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "private"."crypto_assets_sync_requests" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "private"."crypto_assets_sync_state" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "private"."market_fx_sync_requests" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "private"."market_fx_sync_state" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "private"."market_pair_admin_audit" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "private"."market_price_refresh_control" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "private"."market_price_sync_requests" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "private"."toman_refresh_scheduler_credentials" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."admin_market_listings" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."asset_balances" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."bit24_exchange_sync_requests" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."coin_review_reports" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."coin_reviews" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."conditional_orders" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."crypto_asset_catalog_state" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."crypto_assets" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."demo_trading_fees" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."demo_trading_pairs" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."exchange_asset_observations" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."exchange_asset_sync_requests" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."market_fx_rates" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."market_prices" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."market_toman_price_history" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."market_toman_prices" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."order_reservations" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."orders" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."profiles" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."toman_market_refresh_lease" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."trades" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."transactions" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."wallets" ENABLE ROW LEVEL SECURITY;

-- public.orders
CREATE TRIGGER guard_active_account_orders BEFORE INSERT ON orders FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();

-- public.trades
CREATE TRIGGER guard_active_account_trades BEFORE INSERT ON trades FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();

-- public.transactions
CREATE TRIGGER guard_active_account_transactions BEFORE INSERT ON transactions FOR EACH ROW EXECUTE FUNCTION private.guard_active_account_writes();

-- public.admin_market_listings
CREATE TRIGGER admin_market_listing_unique_ticker BEFORE INSERT OR UPDATE OF coingecko_id ON admin_market_listings FOR EACH ROW EXECUTE FUNCTION private.enforce_unique_admin_market_listing_symbol();

-- public.exchange_asset_observations
CREATE TRIGGER trg_auto_list_verified_exchange_asset AFTER INSERT OR UPDATE OF match_status, coingecko_id, is_active ON exchange_asset_observations FOR EACH ROW EXECUTE FUNCTION private.auto_list_verified_exchange_asset();

-- Captured owned sequences (2026-12-08); source owner/ACLs intentionally not replayed.
CREATE SEQUENCE "private"."market_pair_admin_audit_id_seq"
  AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807
  START WITH 1 CACHE 1 NO CYCLE;
ALTER SEQUENCE "private"."market_pair_admin_audit_id_seq"
  OWNED BY "private"."market_pair_admin_audit"."id";

CREATE SEQUENCE "public"."exchange_asset_observations_id_seq"
  AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807
  START WITH 1 CACHE 1 NO CYCLE;
ALTER SEQUENCE "public"."exchange_asset_observations_id_seq"
  OWNED BY "public"."exchange_asset_observations"."id";

CREATE SEQUENCE "public"."market_toman_price_history_id_seq"
  AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807
  START WITH 1 CACHE 1 NO CYCLE;
ALTER SEQUENCE "public"."market_toman_price_history_id_seq"
  OWNED BY "public"."market_toman_price_history"."id";

CREATE SEQUENCE "public"."market_toman_prices_id_seq"
  AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807
  START WITH 1 CACHE 1 NO CYCLE;
ALTER SEQUENCE "public"."market_toman_prices_id_seq"
  OWNED BY "public"."market_toman_prices"."id";

COMMIT;
