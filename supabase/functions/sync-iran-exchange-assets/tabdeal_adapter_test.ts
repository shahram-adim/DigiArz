import { extractTabdealMarkets, parseTabdealMarket } from "./tabdeal_adapter.ts";

function assert(ok: unknown, message: string): asserts ok {
  if (!ok) throw new Error(message);
}

// Field names and values below follow Tabdeal's published exchangeInfo example.
const documentedMarket = {
  symbol: "BTCIRT",
  tabdealSymbol: "BTC_IRT",
  status: "TRADING",
  baseAsset: "BTC",
  baseAssetPrecision: "8",
  quoteAsset: "IRT",
  quoteAssetPrecision: "8",
  baseCommissionPrecision: "8",
  quoteCommissionPrecision: "8",
  orderTypes: ["LIMIT", "STOP_LOSS_LIMIT", "MARKET"],
  icebergAllowed: false,
  ocoAllowed: true,
  quoteOrderQtyMarketAllowed: false,
  allowTrailingStop: false,
  isSpotTradingAllowed: true,
  isMarginTradingAllowed: false,
  filters: [
    { filterType: "PRICE_FILTER", minPrice: "300.00000000", maxPrice: "30000000000.00000000", tickSize: "1.00000000" },
    { filterType: "PERCENT_PRICE", multiplierUp: 5.0, multiplierDown: 0.2, avgPriceMins: 5 },
    { filterType: "LOT_SIZE", minQty: "0.00005000", stepSize: "0.00000001" },
    { filterType: "MIN_NOTIONAL", minNotional: "99000.00000000", applyToMarket: false, avgPriceMins: 5 },
    { filterType: "MARKET_LOT_SIZE", minQty: "0.00005000", maxQty: "0.99250018", stepSize: "0.00000001" },
  ],
  permissions: ["SPOT"],
};
const active = documentedMarket;

Deno.test("Tabdeal parser accepts the published exchangeInfo market sample", () => {
  const parsed = parseTabdealMarket(documentedMarket);
  assert(parsed, "documented Tabdeal market rejected");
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

Deno.test("Tabdeal exchangeInfo supports the documented top-level array and fails closed on unknown envelopes", () => {
  assert(extractTabdealMarkets([documentedMarket]).length === 1, "documented array response not extracted");
  assert(extractTabdealMarkets({ symbols: [documentedMarket] }).length === 1, "symbols envelope not extracted");
  assert(extractTabdealMarkets({ data: { symbols: [documentedMarket] } }).length === 1, "data.symbols envelope not extracted");
  let rejected = false;
  try { extractTabdealMarkets({ data: { ticker: [documentedMarket] } }); } catch { rejected = true; }
  assert(rejected, "unrecognized response shape must fail closed");
});
