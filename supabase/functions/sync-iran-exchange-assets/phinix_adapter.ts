export type PhinixMarket = {
  market_symbol: string;
  base_symbol: string;
  quote_symbol: string;
  asset_name: string | null;
  is_active: boolean;
};

function clean(value: unknown): string | null {
  if (typeof value !== "string" && typeof value !== "number") return null;
  const normalized = String(value).trim().toUpperCase();
  return /^[A-Z0-9]{2,20}$/.test(normalized) ? normalized : null;
}

/**
 * Parse one row from Phinix's official public GET /v1/markets response.
 * The documented example uses BTCTMN, BTC, TMN and faBaseAsset.
 * TMN is deliberately preserved: the provider explicitly labels it Toman.
 * Missing active status is not inferred from presence in the response.
 */
export function parsePhinixMarket(value: unknown): PhinixMarket | null {
  if (!value || typeof value !== "object" || Array.isArray(value)) return null;
  const row = value as Record<string, unknown>;
  const market = typeof row.symbol === "string" ? row.symbol.trim().toUpperCase() : "";
  const base = clean(row.baseAsset);
  const quote = clean(row.quoteAsset);
  if (!/^[A-Z0-9_-]{2,40}$/.test(market) || !base || !quote || base === quote) return null;
  const rawName = row.faBaseAsset;
  const assetName = typeof rawName === "string" && rawName.trim().length > 0
    ? rawName.trim().slice(0, 120)
    : null;
  return {
    market_symbol: market,
    base_symbol: base,
    quote_symbol: quote,
    asset_name: assetName,
    is_active: row.is_active === true || row.isActive === true,
  };
}
