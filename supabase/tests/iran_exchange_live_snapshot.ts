import {
  fetchAllArzinjaMarkets,
  parseArzinjaMarket,
} from "../functions/sync-iran-exchange-assets/arzinja_adapter.ts";

const endpoint = "https://api-v2.arzinja.app/api/v1/services/market/all-market";
const raw = await fetchAllArzinjaMarkets({ url: endpoint, timeoutMs: 15000, perPage: 100 });
const parsed = raw.map(parseArzinjaMarket);
if (parsed.some((row) => row === null)) {
  throw new Error("Arzinja live P2P snapshot contains malformed rows; refusing to summarize partial data");
}
const markets = parsed.filter((row) => row !== null);
const baseAssets = [...new Set(markets.map((row) => row.base_symbol))].sort();
const quoteAssets = [...new Set(markets.map((row) => row.quote_symbol))].sort();
const active = markets.filter((row) => row.is_active);
console.log(JSON.stringify({
  provider: "arzinja",
  provider_type: "p2p",
  captured_at: new Date().toISOString(),
  raw_market_rows: raw.length,
  valid_market_rows: markets.length,
  active_market_rows: active.length,
  inactive_market_rows: markets.length - active.length,
  unique_base_assets: baseAssets.length,
  base_assets: baseAssets,
  quote_assets: quoteAssets,
  active_market_symbols: active.map((row) => row.market_symbol).sort(),
}, null, 2));
