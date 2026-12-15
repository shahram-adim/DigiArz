'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { isBitpinMarketActive } = require('../supabase/functions/sync-iran-exchange-assets/bitpin-market-status.mjs');

const source = fs.readFileSync(
  path.join(__dirname, '../supabase/functions/sync-iran-exchange-assets/index.ts'),
  'utf8',
);

test('Bitpin catalog sync reads public markets, not ticker statistics', () => {
  assert.match(source, /id: "bitpin", url: "https:\\/\\/api\\.bitpin\\.org\\/api\\/v1\\/mkt\\/markets\\//);
  assert.doesNotMatch(source, /id: "bitpin", url: "https:\\/\\/api\\.bitpin\\.ir\\/api\\/v1\\/mkt\\/tickers\\//);
});

test('Bitpin public market fixture accepts only explicit tradable and unsuspended booleans', () => {
  const fixture = [
    { symbol: 'BTC_IRT', base: 'BTC', quote: 'IRT', tradable: true, suspended: false, price_precision: 0, base_amount_precision: 8, quote_amount_precision: 0 },
    { symbol: 'USDT_IRT', base: 'USDT', quote: 'IRT', tradable: true, suspended: false, price_precision: 0, base_amount_precision: 2, quote_amount_precision: 0 },
    { symbol: 'ETH_USDT', base: 'ETH', quote: 'USDT', tradable: false, suspended: true, price_precision: 2, base_amount_precision: 4, quote_amount_precision: 2 },
  ];
  assert.deepEqual(fixture.map(isBitpinMarketActive), [true, true, false]);
  assert.equal(isBitpinMarketActive({ symbol: 'XRP_IRT', tradable: true }), false);
  assert.equal(isBitpinMarketActive({ symbol: 'XRP_IRT', tradable: 'true', suspended: false }), false);
  assert.equal(isBitpinMarketActive({ symbol: 'XRP_IRT', tradable: true, suspended: 0 }), false);
  assert.equal(isBitpinMarketActive({ symbol: 'XRP_IRT', tradable: false, suspended: false }), false);
});

test('catalog sync delegates Bitpin activity to the tested pure contract', () => {
  assert.ok(source.includes('import { isBitpinMarketActive } from "./bitpin-market-status.mjs";'));
  assert.ok(source.includes('is_active: exchange.id === "bitpin" ? isBitpinMarketActive(o) : !inactive,'));
  assert.ok(source.includes("source_payload: o"));
});
