'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { extractRaastinMarkets } = require('../supabase/functions/sync-iran-exchange-assets/raastin-parser.js');

test('Raastin parser reads documented fields and preserves quote unit', () => {
  const rows = extractRaastinMarkets({ results: [
    { name: 'BTCUSDT', asset: 'BTC', base_asset: 'USDT', enable: true },
    { name: 'BTCIRT', asset: 'BTC', base_asset: 'IRT', enable: true },
  ] }, 'https://api.raastin.com/api/v1/market/symbols/');
  assert.equal(rows.length, 2);
  assert.deepEqual(rows.map(x => [x.market_symbol, x.base_symbol, x.quote_symbol]), [['BTCUSDT', 'BTC', 'USDT'], ['BTCIRT', 'BTC', 'IRT']]);
  assert.ok(rows.every(x => x.is_active));
});

test('disabled and unknown-status markets are not activated', () => {
  const rows = extractRaastinMarkets([
    { name: 'OLDUSDT', asset: 'OLD', base_asset: 'USDT', enable: false },
    { name: 'UNKNOWNUSDT', asset: 'UNKNOWN', base_asset: 'USDT' },
  ], 'https://api.raastin.com/api/v1/market/symbols/');
  assert.equal(rows.length, 2);
  assert.equal(rows[0].is_active, false);
  assert.equal(rows[1].is_active, false);
});

test('malformed symbols are rejected and duplicate markets are collapsed', () => {
  const rows = extractRaastinMarkets([
    { name: 'BTCUSDT', asset: 'BTC', base_asset: 'USDT', enable: true },
    { name: 'BTCUSDT', asset: 'BTC', base_asset: 'USDT', enable: false },
    { name: 'bad market', asset: 'BAD', base_asset: 'USDT', enable: true },
    { name: 'ETHUSDT', asset: 'ETH', base_asset: 'USDT', enable: true },
  ], 'https://api.raastin.com/api/v1/market/symbols/');
  assert.equal(rows.length, 2);
  assert.equal(rows[0].is_active, false);
  assert.equal(rows[1].market_symbol, 'ETHUSDT');
});
