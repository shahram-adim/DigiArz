'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const sourcePath = path.join(
  __dirname,
  '..',
  'supabase',
  'drafts',
  '2026-12-05_captured_live_refresh_crypto_assets.sql'
);
const source = fs.readFileSync(sourcePath, 'utf8');

test('captured live crypto catalog refresh source remains a read-only evidence artifact', () => {
  assert.match(source, /READ-ONLY CAPTURE/);
  assert.match(source, /NOT a migration/);
  assert.match(source, /CREATE OR REPLACE FUNCTION public\.refresh_crypto_assets\(\)/);
});

test('catalog refresh keeps the existing request serialization and bounded CoinGecko page size', () => {
  assert.match(source, /pg_advisory_xact_lock\(20261108, 500\)/);
  assert.match(source, /'&per_page=250'/);
  assert.match(source, /timeout_milliseconds\s*:=\s*20000/);
  assert.match(source, /private\.crypto_assets_sync_requests/);
});

test('catalog scan completion retains the one-day full-rescan gate', () => {
  assert.match(source, /v_scan_complete\s+AND\s*\([\s\S]*?v_last_sync\s+IS\s+NULL[\s\S]*?v_last_sync\s*<\s*NOW\(\)\s*-\s*INTERVAL\s+'1 day'/);
  assert.match(source, /SET\s+next_page\s*=\s*1,\s*scan_complete\s*=\s*FALSE/);
});

test('successful catalog pages update USD quotes and derive Toman only from fresh USD_IRT', () => {
  assert.match(source, /current_price_usd/);
  assert.match(source, /price_toman\s*=\s*COALESCE\(/);
  assert.match(source, /updated_at\s*>=\s*NOW\(\)\s*-\s*INTERVAL\s+'30 minutes'/);
});
