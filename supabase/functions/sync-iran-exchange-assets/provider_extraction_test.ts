import { extractExchangeObservations, type ExchangeConfig } from "./provider_extraction.ts";

function assert(condition: unknown, message: string): asserts condition {
  if (!condition) throw new Error(message);
}

const sarrafex: ExchangeConfig = { id: "sarrafex", url: "https://api.sarrafex.com/Exchanger/query/market", kind: "sarrafex" };
const generic: ExchangeConfig = { id: "sample", url: "https://example.test/markets", kind: "markets" };

Deno.test("extracts a single Sarrafex market with explicit base and quote identity", () => {
  const rows = extractExchangeObservations(sarrafex, { value: [
    { symbol: "ADAUSDT", counterAssetId: "ADA", baseAssetId: "USDT", enName: "Cardano", canBuy: true, canSell: true },
  ] });
  assert(rows.length === 1, "expected one Sarrafex observation");
  assert(rows[0].base_symbol === "ADA" && rows[0].quote_symbol === "USDT", "base/quote identity changed");
  assert(rows[0].is_active === true, "two-sided market should be active");
});

Deno.test("drops a market key when duplicate provider rows disagree on base/quote identity", () => {
  const rows = extractExchangeObservations(generic, [
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha", is_active: true },
    { symbol: "ABCUSDT", baseAsset: "XYZ", quoteAsset: "USDT", name: "Xyz", is_active: true },
  ]);
  assert(rows.length === 0, "conflicting duplicate market identity must fail closed");
});

Deno.test("identical duplicate identities collapse conservatively to inactive", () => {
  const rows = extractExchangeObservations(generic, [
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha", is_active: true },
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha", is_active: false },
  ]);
  assert(rows.length === 1, "identical duplicate market identity should be deduplicated");
  assert(rows[0].is_active === false, "an inactive duplicate must prevent active admission");
});

Deno.test("conflicting duplicate names are cleared before canonical matching", () => {
  const rows = extractExchangeObservations(generic, [
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha", is_active: true },
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha Token", is_active: true },
  ]);
  assert(rows.length === 1, "same identity duplicate should remain one observation");
  assert(rows[0].asset_name === null, "conflicting names must not influence canonical matching");
});

Deno.test("unknown provider status fails closed instead of being assumed active", () => {
  const rows = extractExchangeObservations(generic, [
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha" },
  ]);
  assert(rows.length === 1, "market identity should still be staged");
  assert(rows[0].is_active === false, "missing status must not be treated as active");
});

Deno.test("explicit listed provider status is recognized as active", () => {
  const rows = extractExchangeObservations(generic, [
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha", status: "LISTED" },
  ]);
  assert(rows.length === 1, "expected one observation");
  assert(rows[0].is_active === true, "explicit LISTED status should be active");
});

Deno.test("Kifpool catalog stages canonical metadata without quote or Spot permission", () => {
  const kifpool: ExchangeConfig = { id: "kifpool", url: "https://kifpool.me/api/graphql", kind: "kifpool" };
  const rows = extractExchangeObservations(kifpool, {
    data: { coinList: { coins: [
      { symbol: "BTC", nameId: "bitcoin", name: "Bitcoin", faName: "بیت کوین", price: 90000 },
      { symbol: "ETH", nameId: "ethereum", name: "Ethereum", faName: "اتریوم", price: 3000 },
    ] } },
  });
  assert(rows.length === 2, "both catalog assets should be staged");
  assert(rows.every(row => row.quote_symbol === null && row.is_active === false), "catalog rows must have no quote and remain non-tradable");
  assert(rows.find(row => row.base_symbol === "BTC")?.asset_name === "Bitcoin", "English identity name should be retained");
  assert((rows.find(row => row.base_symbol === "BTC")?.source_payload as Record<string, unknown>).nameId === "bitcoin", "canonical nameId evidence must be retained");
  let duplicateRejected = false;
  try {
    extractExchangeObservations(kifpool, { data: { coinList: { coins: [
      { symbol: "ABC", nameId: "alpha", name: "Alpha" },
      { symbol: "ABC", nameId: "alpha-2", name: "Alpha 2" },
    ] } } });
  } catch { duplicateRejected = true; }
  assert(duplicateRejected, "duplicate symbols must fail closed rather than overwrite catalog identity");
});

Deno.test("extracts documented Bit24 v2 market and keeps Spot inactive without explicit permission", async () => {
  const { extractExchangeObservations } = await import("./provider_extraction.ts");
  const rows = extractExchangeObservations(
    { id: "bit24", url: "https://rest.bit24.cash/pro/capi/v2/markets", kind: "bit24" },
    [{
      id: 21, market_name: "BTC/IRT",
      base_coin: { symbol: "BTC", name: "Bitcoin", fa_name: "بیت کوین" },
      quote_coin: { symbol: "IRT", name: "Toman", fa_name: "تومان" },
      margin_order_status: { index: 1, name: "فعال" },
      bot_order_status: { index: 1, name: "فعال" },
    }],
  );
  assert(rows.length === 1, "expected one Bit24 observation");
  assert(rows[0].base_symbol === "BTC" && rows[0].quote_symbol === "IRT", "Bit24 pair identity mismatch");
  assert(rows[0].asset_name === "بیت کوین", "Bit24 Persian asset name missing");
  assert(rows[0].is_active === false, "margin/bot status must not imply Spot permission");
  assert((rows[0].source_payload as Record<string, unknown>).market_name === "BTC/IRT", "provider payload lost");

  const spotRows = extractExchangeObservations(
    { id: "bit24", url: "https://rest.bit24.cash/pro/capi/v2/markets", kind: "bit24" },
    [{
      id: 22, market_name: "BTC/IRT",
      base_coin: { symbol: "BTC", name: "Bitcoin", fa_name: "بیت کوین" },
      quote_coin: { symbol: "IRT", name: "Toman", fa_name: "تومان" },
      is_spot_trading_allowed: true,
    }],
  );
  assert(spotRows.length === 1 && spotRows[0].is_active === false, "undocumented Spot extension must be ignored; no verified Spot signal exists");
});

Deno.test("extracts Tabdeal exchangeInfo with strict spot trading permission", async () => {
  const { extractExchangeObservations } = await import("./provider_extraction.ts");
  const rows = extractExchangeObservations(
    { id: "tabdeal", url: "https://api1.tabdeal.org/r/api/v1/exchangeInfo", kind: "tabdeal" },
    [
      { symbol: "BTCIRT", tabdealSymbol: "BTC_IRT", status: "TRADING", baseAsset: "BTC", quoteAsset: "IRT", isSpotTradingAllowed: true },
      { symbol: "ETHIRT", status: "BREAK", baseAsset: "ETH", quoteAsset: "IRT", isSpotTradingAllowed: true },
      { symbol: "SOLUSDT", status: "TRADING", baseAsset: "SOL", quoteAsset: "USDT", isSpotTradingAllowed: false },
    ],
  );
  assert(rows.length === 3, "expected all three market observations");
  const btc = rows.find(row => row.market_symbol === "BTCIRT");
  const eth = rows.find(row => row.market_symbol === "ETHIRT");
  const sol = rows.find(row => row.market_symbol === "SOLUSDT");
  assert(btc?.is_active === true, "TRADING spot market should be active");
  assert(eth?.is_active === false, "BREAK market should be inactive");
  assert(sol?.is_active === false, "non-spot market should be inactive");
});

Deno.test("extracts OK-EX official Spot pairs and honors isTrade strictly", () => {
  const config: ExchangeConfig = {
    id: "okex",
    url: "https://sapi.ok-ex.io/api/v1/spot/public/pairs",
    kind: "okex",
  };
  const rows = extractExchangeObservations(config, [
    { symbol: "BTCUSDT", base: "BTC", quote: "USDT", isTrade: true },
    { symbol: "ETHUSDT", base: "ETH", quote: "USDT", isTrade: false },
    { symbol: "SOLUSDT", base: "SOL", quote: "USDT", isTrade: "true" },
  ]);
  assert(rows.length === 3, "expected all valid OK-EX market observations");
  assert(rows.find(row => row.market_symbol === "BTCUSDT")?.is_active === true, "isTrade=true should be active");
  assert(rows.find(row => row.market_symbol === "ETHUSDT")?.is_active === false, "isTrade=false should be inactive");
  assert(rows.find(row => row.market_symbol === "SOLUSDT")?.is_active === false, "string status must not be treated as true");
  assert(rows[0].asset_name === null, "no undocumented human name should be invented");
});
