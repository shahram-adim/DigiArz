import {
  fetchAllArzinjaMarkets,
  parseArzinjaMarket,
} from "../functions/sync-iran-exchange-assets/arzinja_adapter.ts";

const endpoint = "https://api-v2.arzinja.app/api/v1/market/all-market";
const raw = await fetchAllArzinjaMarkets({ url: endpoint, timeoutMs: 15000, perPage: 100 });
const parsed = raw.map(parseArzinjaMarket);
if (parsed.some((row) => row === null)) {
  throw new Error("Arzinja live P2P snapshot contains malformed rows; refusing partial data");
}
const markets = parsed.filter((row) => row !== null);
const active = markets.filter((row) => row.is_active);
console.log(JSON.stringify({
  provider: "arzinja",
  provider_type: "p2p",
  captured_at: new Date().toISOString(),
  raw_market_rows: raw.length,
  valid_market_rows: markets.length,
  active_market_rows: active.length,
  unique_base_assets: new Set(markets.map((row) => row.base_symbol)).size,
  markets: markets.map((row) => ({
    market_symbol: row.market_symbol,
    base_symbol: row.base_symbol,
    quote_symbol: row.quote_symbol,
    asset_name: row.asset_name,
    asset_slug: row.asset_slug,
    is_active: row.is_active,
  })).sort((a,b) => a.base_symbol.localeCompare(b.base_symbol)),
}, null, 2));
