const test = require('node:test');
const assert = require('node:assert/strict');
const { normalizeRaastinMarkets } = require('../src/exchange-discovery/raastin.js');

test('normalizes Raastin public market rows without inventing asset identity', () => {
  const rows = normalizeRaastinMarkets([
    { name: 'BTCUSDT', asset: 'BTC', base_asset: 'USDT', enable: true },
    { name: 'ETHIRT', asset: 'ETH', base_asset: 'IRT', enable: false }
  ]);

  assert.equal(rows.length, 2);
  assert.deepEqual(rows.map(x => x.market_symbol), ['BTCUSDT', 'ETHIRT']);
  assert.equal(rows[1].quote_symbol, 'IRT');
  assert.equal(rows[1].is_active, false);
  assert.ok(rows.every(x => x.exchange === 'raastin'));
  assert.ok(rows.every(x => x.asset_name === null));
  assert.ok(rows.every(x => x.source_payload && typeof x.source_payload === 'object'));
});

test('accepts documented single-market object and common list wrappers', () => {
  const one = normalizeRaastinMarkets({
    name: 'BTCUSDT', asset: 'BTC', base_asset: 'USDT', enable: true
  });
  const results = normalizeRaastinMarkets({ results: [
    { name: 'BTCUSDT', asset: 'BTC', base_asset: 'USDT', enable: true }
  ] });
  const data = normalizeRaastinMarkets({ data: [
    { name: 'BTCUSDT', asset: 'BTC', base_asset: 'USDT', enable: true }
  ] });
  assert.equal(one.length, 1);
  assert.deepEqual(results, data);
});

test('deduplicates identical markets but rejects conflicting duplicate identities', () => {
  const row = { name: 'BTCUSDT', asset: 'BTC', base_asset: 'USDT', enable: true };
  assert.equal(normalizeRaastinMarkets([row, { ...row }]).length, 1);
  assert.throws(() => normalizeRaastinMarkets([
    row,
    { ...row, asset: 'WBTC' }
  ]), /Conflicting duplicate/);
});

test('fails closed for malformed symbols, market/base mismatch and missing enable flag', () => {
  assert.throws(() => normalizeRaastinMarkets([
    { name: 'BTCUSDT', asset: 'BTC', base_asset: 'IRT', enable: true }
  ]), /Invalid or ambiguous/);
  assert.throws(() => normalizeRaastinMarkets([
    { name: 'BTC/USDT', asset: 'BTC', base_asset: 'USDT', enable: true }
  ]), /Invalid or ambiguous/);
  assert.throws(() => normalizeRaastinMarkets([
    { name: 'BTCUSDT', asset: 'BTC', base_asset: 'USDT', enable: 'true' }
  ]), /Invalid or ambiguous/);
  assert.throws(() => normalizeRaastinMarkets({ markets: [] }), /Unsupported/);
});
