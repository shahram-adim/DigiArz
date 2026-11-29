import { assertEquals, assertNull } from "jsr:@std/assert";
import { parseRaastinMarket } from "./raastin_adapter.ts";

Deno.test("parses Raastin USDT market with documented field semantics", () => {
  assertEquals(
    parseRaastinMarket({ name: "BTCUSDT", asset: "BTC", base_asset: "USDT", enable: true }),
    { market_symbol: "BTCUSDT", base_symbol: "BTC", quote_symbol: "USDT" },
  );
});

Deno.test("preserves IRT quote instead of assuming Toman", () => {
  assertEquals(
    parseRaastinMarket({ name: "USDTIRT", asset: "USDT", base_asset: "IRT", enable: true }),
    { market_symbol: "USDTIRT", base_symbol: "USDT", quote_symbol: "IRT" },
  );
});

Deno.test("rejects incomplete or malformed market identity", () => {
  assertNull(parseRaastinMarket({ name: "BTCIRT", asset: "BTC" }));
  assertNull(parseRaastinMarket({ name: "BTC/IRT", asset: "BTC", base_asset: "IRT" }));
});
