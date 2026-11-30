import { parseOkexSpotPair } from "./okex_adapter.ts";

function assertEqual(actual: unknown, expected: unknown): void {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    throw new Error(`Expected ${JSON.stringify(expected)}, got ${JSON.stringify(actual)}`);
  }
}

Deno.test("parses the documented OK-EX Spot pair identity without rewriting provider symbol", () => {
  assertEqual(parseOkexSpotPair({
    symbol: "BTCUSDT",
    base: "BTC",
    quote: "USDT",
    priceTick: 0.01,
    quantityTick: 0.00001,
    minNotional: 10,
    maxNotional: 1000000,
    orderTypes: "LIMIT,MARKET,STOP_LIMIT,STOP_MARKET",
    isTrade: true,
    isCancelOrder: true,
  }), {
    market_symbol: "BTCUSDT",
    base_symbol: "BTC",
    quote_symbol: "USDT",
    is_active: true,
  });
});

Deno.test("does not activate disabled, missing, or non-boolean OK-EX isTrade status", () => {
  assertEqual(parseOkexSpotPair({ symbol: "BTCUSDT", base: "BTC", quote: "USDT", isTrade: false })?.is_active, false);
  assertEqual(parseOkexSpotPair({ symbol: "BTCUSDT", base: "BTC", quote: "USDT" })?.is_active, false);
  assertEqual(parseOkexSpotPair({ symbol: "BTCUSDT", base: "BTC", quote: "USDT", isTrade: "true" })?.is_active, false);
});

Deno.test("rejects malformed OK-EX market identity and never derives base/quote from ticker suffix", () => {
  assertEqual(parseOkexSpotPair({ symbol: "BTCUSDT", base: "BTC" }), null);
  assertEqual(parseOkexSpotPair({ symbol: "BTCUSDT", base: "BTC", quote: "USDT", isTrade: true, status: "TRADING" })?.market_symbol, "BTCUSDT");
  assertEqual(parseOkexSpotPair({ symbol: "BTC/USDT", base: "BTC", quote: "USDT", isTrade: true }), null);
});
