import { parseRaastinMarket } from "./raastin_adapter.ts";

function assertEqual(actual: unknown, expected: unknown): void {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    throw new Error(`Expected ${JSON.stringify(expected)}, got ${JSON.stringify(actual)}`);
  }
}

Deno.test("parses Raastin USDT market with documented field semantics", () => {
  assertEqual(
    parseRaastinMarket({ name: "BTCUSDT", asset: "BTC", base_asset: "USDT", enable: true }),
    { market_symbol: "BTCUSDT", base_symbol: "BTC", quote_symbol: "USDT" },
  );
});

Deno.test("preserves IRT quote instead of assuming Toman", () => {
  assertEqual(
    parseRaastinMarket({ name: "USDTIRT", asset: "USDT", base_asset: "IRT", enable: true }),
    { market_symbol: "USDTIRT", base_symbol: "USDT", quote_symbol: "IRT" },
  );
});

Deno.test("rejects incomplete or malformed market identity", () => {
  assertEqual(parseRaastinMarket({ name: "BTCIRT", asset: "BTC" }), null);
  assertEqual(parseRaastinMarket({ name: "BTC/IRT", asset: "BTC", base_asset: "IRT" }), null);
});
