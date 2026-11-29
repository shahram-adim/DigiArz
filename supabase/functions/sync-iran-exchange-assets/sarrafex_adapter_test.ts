import { parseSarrafexMarket } from './sarrafex_adapter.ts';

function assertEqual(actual: unknown, expected: unknown): void {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) throw new Error(`Expected ${JSON.stringify(expected)}, got ${JSON.stringify(actual)}`);
}

Deno.test('parses Sarrafex ADA/USDT market with documented quote/base semantics', () => {
  assertEqual(parseSarrafexMarket({ symbol: 'ADAUSDT', pair: 'ADA/USDT', counterAssetId: 'ADA', baseAssetId: 'USDT', faName: 'کاردانو', enName: 'Cardano', canBuy: true, canSell: true }), {
    market_symbol: 'ADAUSDT', base_symbol: 'ADA', quote_symbol: 'USDT', asset_name: 'Cardano', is_active: true,
  });
});

Deno.test('does not activate one-sided or disabled Sarrafex markets', () => {
  assertEqual(parseSarrafexMarket({ symbol: 'ADAUSDT', counterAssetId: 'ADA', baseAssetId: 'USDT', canBuy: true, canSell: false })?.is_active, false);
  assertEqual(parseSarrafexMarket({ symbol: 'ADAUSDT', counterAssetId: 'ADA', baseAssetId: 'USDT', canBuy: false, canSell: false })?.is_active, false);
});

Deno.test('rejects malformed Sarrafex market identity', () => {
  assertEqual(parseSarrafexMarket({ symbol: 'ADA/USDT', counterAssetId: 'ADA', baseAssetId: 'USDT' }), null);
  assertEqual(parseSarrafexMarket({ symbol: 'ADAUSDT', counterAssetId: 'ADA' }), null);
});

Deno.test('does not pass a Persian-only label into the Latin canonical matcher', () => {
  const parsed = parseSarrafexMarket({ symbol: 'ADAUSDT', counterAssetId: 'ADA', baseAssetId: 'USDT', faName: 'کاردانو', canBuy: true, canSell: true });
  assertEqual(parsed?.asset_name, null);
});
