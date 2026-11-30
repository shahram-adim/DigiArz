'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const source = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/index.ts', 'utf8');
const extraction = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/provider_extraction.ts', 'utf8');
const tabdeal = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/tabdeal_adapter.ts', 'utf8');

test('Iran exchange discovery wires Raastin and Sarrafex to their dedicated adapters', () => {
  assert.match(source, /id: "raastin", url: "https:\\/\\/api\\.raastin\\.com\\/api\\/v1\\/market\\/symbols\\//);
  assert.match(source, /id: "sarrafex", url: "https:\\/\\/api\\.sarrafex\\.com\\/Exchanger\\/query\\/market/);
  assert.match(source, /id: "bitpin", url: "https:\\/\\/api\\.bitpin\\.ir\\/api\\/v1\\/mkt\\/markets\\//);
  assert.match(extraction, /"tradable"/);
  assert.match(extraction, /parseBit24Market\\(source\\)/);
  assert.match(extraction, /parseTabdealMarket\\(source\\)/);
  assert.match(tabdeal, /isSpotTradingAllowed/);
  assert.match(extraction, /parseRaastinMarket\\(source\\)/);
  assert.match(extraction, /parseSarrafexMarket\\(source\\)/);
  assert.match(extraction, /keys\\.includes\\("name"\\) && keys\\.includes\\("asset"\\) && keys\\.includes\\("base_asset"\\)/);
  assert.doesNotMatch(source, /extractRaastinMarkets/);
});

test('Iran exchange observation upsert retains provider payload and active flag', () => {
  assert.match(extraction, /source_payload: source, is_active: isActive/);
  assert.match(source, /import \\{ upsertExchangeObservations \\} from "\\.\\/postgrest_upsert\\.ts"/);
  assert.match(source, /upsertExchangeObservations\\(\\{/);
  const upsert = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/postgrest_upsert.ts', 'utf8');
  assert.match(upsert, /exchange_asset_observations\\?on_conflict=exchange,market_symbol/);
  // Exact Prefer semantics are asserted behaviorally by postgrest_upsert_test.ts.
});

test('provider ingestion uses bounded fetch concurrency and keeps database writes outside the worker mapper', () => {
  assert.match(source, /import \\{ mapWithConcurrency \\} from "\\.\\/bounded_concurrency\\.ts"/);
  assert.match(source, /const providerConcurrency = 4/);
  assert.match(source, /mapWithConcurrency\\(batch, providerConcurrency/);
  assert.match(source, /for \\(const item of fetched\\)/);
  assert.match(source, /PostgREST writes should not create a burst/i);
});
