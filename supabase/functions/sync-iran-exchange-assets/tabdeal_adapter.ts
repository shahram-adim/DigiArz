export type TabdealMarket = {
  symbol: string;
  tabdealSymbol?: string;
  status: string;
  baseAsset: string;
  quoteAsset: string;
  isSpotTradingAllowed?: boolean;
};

const symbolPattern = /^[A-Z0-9]{2,30}$/;
const assetPattern = /^[A-Z0-9]{2,20}$/;

/** Parse only spot markets explicitly marked TRADING by Tabdeal exchangeInfo. */
export function parseTabdealMarket(value: unknown): {
  market_symbol: string;
  base_symbol: string;
  quote_symbol: string;
  asset_name: null;
  is_active: boolean;
} | null {
  if (!value || typeof value !== "object" || Array.isArray(value)) return null;
  const row = value as Record<string, unknown>;
  const symbol = typeof row.symbol === "string" ? row.symbol.trim().toUpperCase() : "";
  const base = typeof row.baseAsset === "string" ? row.baseAsset.trim().toUpperCase() : "";
  const quote = typeof row.quoteAsset === "string" ? row.quoteAsset.trim().toUpperCase() : "";
  const status = typeof row.status === "string" ? row.status.trim().toUpperCase() : "";
  if (!symbolPattern.test(symbol) || !assetPattern.test(base) || !assetPattern.test(quote)) return null;
  return {
    market_symbol: symbol,
    base_symbol: base,
    quote_symbol: quote,
    asset_name: null,
    is_active: status === "TRADING" && row.isSpotTradingAllowed === true,
  };
}

/**
 * Tabdeal's official SDK decodes exchangeInfo as a list of market records.
 * Accept only that top-level array until an authoritative wrapper contract is available.
 */
export function extractTabdealMarkets(payload: unknown): Record<string, unknown>[] {
  if (!Array.isArray(payload)) {
    throw new Error("Tabdeal exchangeInfo response is not the expected top-level market array");
  }
  if (payload.some((x) => !x || typeof x !== "object" || Array.isArray(x))) {
    throw new Error("Tabdeal exchangeInfo contains a malformed market record");
  }
  return payload as Record<string, unknown>[];
}
