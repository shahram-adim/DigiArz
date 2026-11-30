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

/** Accept documented exchangeInfo array and Binance-compatible symbols envelope only. */
export function extractTabdealMarkets(payload: unknown): Record<string, unknown>[] {
  if (Array.isArray(payload)) return payload.filter((x): x is Record<string, unknown> =>
    !!x && typeof x === "object" && !Array.isArray(x)
  );
  if (!payload || typeof payload !== "object") throw new Error("Tabdeal exchangeInfo response is not an object or array");
  const root = payload as Record<string, unknown>;
  if (Array.isArray(root.symbols)) return root.symbols.filter((x): x is Record<string, unknown> =>
    !!x && typeof x === "object" && !Array.isArray(x)
  );
  if (root.data && typeof root.data === "object" && !Array.isArray(root.data)) {
    const data = root.data as Record<string, unknown>;
    if (Array.isArray(data.symbols)) return data.symbols.filter((x): x is Record<string, unknown> =>
      !!x && typeof x === "object" && !Array.isArray(x)
    );
  }
  throw new Error("Tabdeal exchangeInfo symbols list is missing");
}
