import { extractTabdealMarkets, parseTabdealMarket } from "./tabdeal_adapter.ts";

function assert(ok: unknown, message: string): asserts ok {
  if (!ok) throw new Error(message);
}

// Synthetic representative record for parser behavior; not a captured live API response.
const representativeMarket = {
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

Deno.test("Tabdeal parser maps representative spot market identity", () => {
  const parsed = parseTabdealMarket(representativeMarket);
  assert(parsed, "valid representative market rejected");
  assert(parsed.market_symbol === "BTCIRT", "canonical market symbol mismatch");
  assert(parsed.base_symbol === "BTC" && parsed.quote_symbol === "IRT", "base/quote mismatch");
  assert(parsed.is_active, "explicit active spot market should be active");
});

Deno.test("Tabdeal parser keeps halted and non-spot markets inactive", () => {
  const halted = parseTabdealMarket({ ...representativeMarket, status: "BREAK" });
  const noSpot = parseTabdealMarket({ ...representativeMarket, isSpotTradingAllowed: false });
  assert(halted && !halted.is_active, "halted market must remain inactive");
  assert(noSpot && !noSpot.is_active, "non-spot market must remain inactive");
});

Deno.test("Tabdeal parser rejects incomplete or malformed market identities", () => {
  assert(parseTabdealMarket({ ...representativeMarket, quoteAsset: null }) === null, "missing quote accepted");
  assert(parseTabdealMarket({ ...representativeMarket, symbol: "BTC/IRT" }) === null, "invalid symbol accepted");
  assert(parseTabdealMarket(null) === null, "null market accepted");
});

Deno.test("Tabdeal exchangeInfo accepts the SDK-shaped top-level array and fails closed on wrappers", () => {
  assert(extractTabdealMarkets([representativeMarket]).length === 1, "top-level market array not extracted");
  for (const wrapper of [
    { symbols: [representativeMarket] },
    { data: { symbols: [representativeMarket] } },
    { data: [representativeMarket] },
    { data: { ticker: [representativeMarket] } },
  ]) {
    let rejected = false;
    try { extractTabdealMarkets(wrapper); } catch { rejected = true; }
    assert(rejected, "unverified wrapper shape must be rejected");
  }
  let malformed = false;
  try { extractTabdealMarkets([representativeMarket, null]); } catch { malformed = true; }
  assert(malformed, "malformed record in array must reject the complete catalog");
});

Deno.test("Tabdeal parser accepts documented one-character base-asset symbols", () => {
  const parsed = parseTabdealMarket({
    ...representativeMarket,
    symbol: "FIRT",
    baseAsset: "F",
    quoteAsset: "IRT",
  });
  assert(parsed, "valid one-character Tabdeal asset rejected");
  assert(parsed.base_symbol === "F" && parsed.market_symbol === "FIRT", "one-character asset identity mismatch");
  assert(parsed.is_active, "explicit active one-character spot market should be active");
});
