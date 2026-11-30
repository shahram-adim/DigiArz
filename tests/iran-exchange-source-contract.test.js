'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const source = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/index.ts', 'utf8');
const extraction = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/provider_extraction.ts', 'utf8');
const phinix = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/phinix_adapter.ts', 'utf8');
const arzinja = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/arzinja_adapter.ts', 'utf8');
const tabdeal = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/tabdeal_adapter.ts', 'utf8');

test('Iran exchange discovery wires Raastin and Sarrafex to their dedicated adapters', () => {
  assert.ok(source.includes('id: "raastin", url: "https://api.raastin.com/api/v1/market/symbols/'));
  assert.ok(source.includes('id: "sarrafex", url: "https://api.sarrafex.com/Exchanger/query/market'));
  assert.ok(source.includes('id: "phinix", url: "https://api.phinix.ir/v1/markets'));
  assert.ok(source.includes('id: "arzinja", url: "https://api-v2.arzinja.app/api/v1/services/market/all-market'));
  assert.ok(extraction.includes('parseArzinjaMarket(source)'));
  assert.ok(extraction.includes('extractArzinjaMarkets(payload)'));
  assert.ok(arzinja.includes('provider_type'));
  assert.ok(arzinja.includes('buyStatus === 1 && row.sellStatus === 1 && row.exchangeStatus === 1'));
  assert.ok(extraction.includes('parsePhinixMarket(source)'));
  assert.ok(phinix.includes('faBaseAsset'));
  assert.ok(source.includes('id: "okex", url: "https://sapi.ok-ex.io/api/v1/spot/public/pairs'));
  assert.equal(source.includes("https://azapi.ok-ex.io/api/v1/asset/otc"), false);
  assert.ok(extraction.includes('parseOkexSpotPair(source)'));
  assert.ok(source.includes('id: "bitpin", url: "https://api.bitpin.ir/api/v1/mkt/markets/'));
  assert.ok(source.includes('id: "ramzinex", url: "https://publicapi.ramzinex.com/exchange/api/v1.0/exchange/pairs'));
  assert.ok(extraction.includes('"tradable"'));
  assert.ok(extraction.includes('parseBit24Market(source)'));
  assert.ok(extraction.includes('parseTabdealMarket(source)'));
  assert.ok(tabdeal.includes('isSpotTradingAllowed'));
  assert.ok(extraction.includes('parseRaastinMarket(source)'));
  assert.ok(extraction.includes('parseSarrafexMarket(source)'));
  assert.ok(extraction.includes('keys.includes("name") && keys.includes("asset") && keys.includes("base_asset")'));
  assert.equal(source.includes("https://azapi.ok-ex.io/api/v1/asset/otc"), false);
});

test('Iran exchange observation upsert retains provider payload and active flag', () => {
  assert.ok(extraction.includes('source_payload: source, is_active: isActive'));
  assert.ok(source.includes('import { upsertExchangeObservations } from "./postgrest_upsert.ts"'));
  assert.ok(source.includes('upsertExchangeObservations({'));
  const upsert = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/postgrest_upsert.ts', 'utf8');
  assert.ok(upsert.includes('exchange_asset_observations?on_conflict=exchange,market_symbol'));
  // Exact Prefer semantics are asserted behaviorally by postgrest_upsert_test.ts.
});

test('provider ingestion uses bounded fetch concurrency and keeps database writes outside the worker mapper', () => {
  assert.ok(source.includes('import { mapWithConcurrency } from "./bounded_concurrency.ts"'));
  assert.ok(source.includes('const providerConcurrency = 4'));
  assert.ok(source.includes('mapWithConcurrency(batch, providerConcurrency'));
  assert.ok(source.includes('for (const item of fetched)'));
  assert.match(source, /PostgREST writes should not create a burst/i);
});
