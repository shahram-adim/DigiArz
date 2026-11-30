import {
  extractTabdealMarkets,
  parseTabdealMarket,
} from "../functions/sync-iran-exchange-assets/tabdeal_adapter.ts";

const endpoint = "https://api1.tabdeal.org/r/api/v1/exchangeInfo";
const response = await fetch(endpoint, { signal: AbortSignal.timeout(15000) });
if (!response.ok) {
  throw new Error(`Tabdeal exchangeInfo HTTP ${response.status}`);
}

let payload: unknown;
try {
  payload = await response.json();
} catch {
  throw new Error("Tabdeal exchangeInfo returned invalid JSON");
}

const raw = extractTabdealMarkets(payload);
const parsed = raw.map(parseTabdealMarket);
const malformed = raw.flatMap((value, index) => parsed[index] === null ? [{
  index,
  keys: Object.keys(value).sort(),
  fields: Object.fromEntries(["symbol", "baseAsset", "quoteAsset", "status", "isSpotTradingAllowed"].map((key) => {
    const field = (value as Record<string, unknown>)[key];
    return [key, typeof field === "string" ? field.slice(0, 80) : field ?? null];
  })),
}] : []);
if (malformed.length > 0) {
  console.error(JSON.stringify({
    provider: "tabdeal",
    malformed_market_rows: malformed.length,
    total_market_rows: raw.length,
    malformed_samples: malformed.slice(0, 20),
  }, null, 2));
  throw new Error("Tabdeal live exchangeInfo contains malformed rows; refusing partial snapshot");
}
const markets = parsed.filter((row) => row !== null);
const activeSpot = markets.filter((row) => row.is_active);
const quoteCounts = Object.fromEntries(
  [...new Set(markets.map((row) => row.quote_symbol))].sort().map((quote) => [
    quote,
    markets.filter((row) => row.quote_symbol === quote).length,
  ]),
);

console.log(JSON.stringify({
  provider: "tabdeal",
  endpoint: "public exchangeInfo",
  captured_at: new Date().toISOString(),
  raw_market_rows: raw.length,
  valid_market_rows: markets.length,
  explicitly_active_spot_markets: activeSpot.length,
  unique_base_assets: new Set(markets.map((row) => row.base_symbol)).size,
  quote_asset_market_counts: quoteCounts,
  active_spot_symbols: activeSpot.map((row) => row.market_symbol).sort(),
}, null, 2));
