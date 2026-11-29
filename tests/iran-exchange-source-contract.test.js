'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const source = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/index.ts', 'utf8');

test('Iran exchange discovery wires Raastin and Sarrafex to their dedicated adapters', () => {
  assert.match(source, /id: "raastin", url: "https:\/\/api\.raastin\.com\/api\/v1\/market\/symbols\//);
  assert.match(source, /id: "sarrafex", url: "https:\/\/api\.sarrafex\.com\/Exchanger\/query\/market/);
  assert.match(source, /id: "bitpin", url: "https:\/\/api\.bitpin\.ir\/api\/v1\/mkt\/markets\//);
  assert.match(source, /"tradable"/);
  assert.match(source, /parseRaastinMarket\(o\)/);
  assert.match(source, /parseSarrafexMarket\(o\)/);
  assert.match(source, /keys\.includes\("name"\) && keys\.includes\("asset"\) && keys\.includes\("base_asset"\)/);
  assert.doesNotMatch(source, /extractRaastinMarkets/);
});

test('Iran exchange observation upsert retains provider payload and active flag', () => {
  assert.match(source, /source_payload: o, is_active: isActive/);
  assert.match(source, /import \{ upsertExchangeObservations \} from "\.\/postgrest_upsert\.ts"/);
  assert.match(source, /upsertExchangeObservations\(\{/);
  const upsert = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/postgrest_upsert.ts', 'utf8');
  assert.match(upsert, /exchange_asset_observations\?on_conflict=exchange,market_symbol/);
  assert.ok(upsert.includes("Prefer") && upsert.includes("resolution=merge-duplicates,return-minimal"));
});

test('provider ingestion uses bounded fetch concurrency and keeps database writes outside the worker mapper', () => {
  assert.match(source, /import \{ mapWithConcurrency \} from "\.\/bounded_concurrency\.ts"/);
  assert.match(source, /const providerConcurrency = 4/);
  assert.match(source, /mapWithConcurrency\(batch, providerConcurrency/);
  assert.match(source, /for \(const item of fetched\)/);
  assert.match(source, /PostgREST writes should not create a burst/i);
});
