import { fetchAllKifpoolCoins } from "../functions/sync-iran-exchange-assets/kifpool_pagination.ts";
import { extractExchangeObservations } from "../functions/sync-iran-exchange-assets/provider_extraction.ts";

const endpoint = "https://kifpool.me/api/graphql";
const body = {
  operationName: "headerCoins",
  variables: { search: "", offset: 0, limit: 2000 },
  extensions: {
    persistedQuery: {
      version: 1,
      sha256Hash: "bb149e99c1d2da2ca162085286128da78a9bd3936198e47e28028e20961f6f3c",
    },
  },
};

const payload = await fetchAllKifpoolCoins({
  url: endpoint,
  headers: {
    accept: "application/json",
    "content-type": "application/json",
    origin: "https://kifpool.me",
    referer: "https://kifpool.me/markets",
    "user-agent": "Mozilla/5.0 DigiArz-market-catalog/1.0",
  },
  body,
  pageSize: 2000,
  timeoutMs: 15000,
});
const observations = extractExchangeObservations(
  { id: "kifpool", url: endpoint, kind: "kifpool" },
  payload,
);
if (observations.length < 100) {
  throw new Error(`Kifpool public catalog unexpectedly small: ${observations.length}`);
}

const uniqueAssets = new Set(observations.map((row) => row.base_symbol));
const active = observations.filter((row) => row.is_active);
const names = observations.filter((row) => typeof row.asset_name === "string" && row.asset_name.trim().length > 0);
console.log(JSON.stringify({
  provider: "kifpool",
  endpoint: "public persisted GraphQL headerCoins query",
  method: "POST (read-only query; no account or wallet operation)",
  captured_at: new Date().toISOString(),
  observations: observations.length,
  unique_base_assets: uniqueAssets.size,
  explicitly_active_rows: active.length,
  rows_with_asset_name: names.length,
  quote_assets: [...new Set(observations.map((row) => row.quote_symbol))].sort(),
  market_symbols: observations.map((row) => row.market_symbol).sort(),
  schema_diagnostics: observations.slice(0, 5).map((row) => {
    const source = row.source_payload && typeof row.source_payload === "object"
      ? row.source_payload as Record<string, unknown>
      : {};
    const statusFields = Object.fromEntries(Object.entries(source)
      .filter(([key]) => /active|status|enable|trad|delist|disable|available|listed|market/i.test(key))
      .map(([key, value]) => [key, value === null ? null : typeof value === "string" || typeof value === "number" || typeof value === "boolean" ? value : Array.isArray(value) ? "array" : "object"]));
    return { symbol: row.market_symbol, keys: Object.keys(source).sort(), status_fields: statusFields };
  }),
}, null, 2));
