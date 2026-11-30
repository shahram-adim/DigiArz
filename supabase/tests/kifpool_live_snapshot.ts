import { fetchAllKifpoolCoins } from "../functions/sync-iran-exchange-assets/kifpool_pagination.ts";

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
const coins = payload.data?.coinList?.coins;
if (!Array.isArray(coins) || coins.length < 100) {
  throw new Error("Kifpool public coin catalog is missing or unexpectedly small");
}
const normalized = coins.map((value, index) => {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new Error(`Kifpool coin row ${index} is malformed`);
  }
  const row = value as Record<string, unknown>;
  const symbol = typeof row.symbol === "string" ? row.symbol.trim().toUpperCase() : "";
  if (!/^[A-Z0-9][A-Z0-9()_.-]{0,39}$/.test(symbol)) {
    const rawSymbol = row.symbol;
    throw new Error(`Kifpool coin row ${index} has invalid symbol metadata: type=${typeof rawSymbol}, value=${typeof rawSymbol === "string" || typeof rawSymbol === "number" ? String(rawSymbol).slice(0, 40) : rawSymbol === null ? "null" : "non-scalar"}`);
  }
  return {
    symbol,
    name_id: typeof row.nameId === "string" ? row.nameId : null,
    name: typeof row.name === "string" ? row.name.slice(0, 100) : null,
    fa_name: typeof row.faName === "string" ? row.faName.slice(0, 100) : null,
  };
});
const uniqueSymbols = new Set(normalized.map((row) => row.symbol));
const duplicateSymbols = normalized.length - uniqueSymbols.size;
console.log(JSON.stringify({
  provider: "kifpool",
  endpoint: "public persisted GraphQL headerCoins query",
  method: "POST (read-only coin-catalog query; no account or wallet operation)",
  captured_at: new Date().toISOString(),
  catalog_rows: normalized.length,
  unique_symbols: uniqueSymbols.size,
  duplicate_symbol_rows: duplicateSymbols,
  noncanonical_ticker_formats: normalized.filter((row) => !/^[A-Z0-9]{1,20}$/.test(row.symbol)).map((row) => row.symbol),
  market_pairs_reported: false,
  spot_tradability_reported: false,
  status: "Coin catalog only; no market or Spot status fields are exposed by this response. Do not infer tradability or synthesize IRT pairs.",
  sample_coins: normalized.slice(0, 25),
}, null, 2));
