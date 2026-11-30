import { extractTabdealMarkets, parseTabdealMarket } from "./tabdeal_adapter.ts";

function assert(ok: unknown, message: string): asserts ok {
  if (!ok) throw new Error(message);
}
const active = {
  symbol: "BTCIRT",
  tabdealSymbol: "BTC_IRT",
  status: "TRADING",
  baseAsset: "BTC",
  quoteAsset: "IRT",
  isSpotTradingAllowed: true,
};

Deno.test("Tabdeal parser preserves base/quote identity and active spot permission", () => {
  const parsed = parseTabdealMarket(active);
  assert(parsed, "valid Tabdeal market rejected");
  assert(parsed.market_symbol === "BTCIRT", "canonical market symbol mismatch");
  assert(parsed.base_symbol === "BTC" && parsed.quote_symbol === "IRT", "base/quote mismatch");
  assert(parsed.is_active, "explicit active spot market should be active");
});

Deno.test("Tabdeal parser keeps non-trading and non-spot markets inactive", () => {
  const halted = parseTabdealMarket({ ...active, status: "BREAK" });
  const noSpot = parseTabdealMarket({ ...active, isSpotTradingAllowed: false });
  assert(halted && !halted.is_active, "halted market must remain inactive");
  assert(noSpot && !noSpot.is_active, "non-spot market must remain inactive");
});

Deno.test("Tabdeal parser rejects incomplete or malformed market identities", () => {
  assert(parseTabdealMarket({ ...active, quoteAsset: null }) === null, "missing quote accepted");
  assert(parseTabdealMarket({ ...active, symbol: "BTC/IRT" }) === null, "invalid symbol accepted");
  assert(parseTabdealMarket(null) === null, "null market accepted");
});

Deno.test("Tabdeal exchangeInfo supports array and symbols envelope without recursive false positives", () => {
  assert(extractTabdealMarkets([active]).length === 1, "array response not extracted");
  assert(extractTabdealMarkets({ symbols: [active] }).length === 1, "symbols response not extracted");
  assert(extractTabdealMarkets({ data: { symbols: [active] } }).length === 1, "data.symbols response not extracted");
  let rejected = false;
  try { extractTabdealMarkets({ data: { ticker: [active] } }); } catch { rejected = true; }
  assert(rejected, "unrecognized response shape must fail closed");
});
