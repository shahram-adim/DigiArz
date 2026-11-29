export type SarrafexMarket = {
  market_symbol: string;
  base_symbol: string;
  quote_symbol: string;
  asset_name: string | null;
  is_active: boolean;
};

/** Parse Sarrafex's public market response.
 * The documented pair example is ADA/USDT: counterAssetId=ADA and baseAssetId=USDT.
 * Require both canBuy and canSell for the single active flag used by DigiArz.
 */
export function parseSarrafexMarket(value: Record<string, unknown>): SarrafexMarket | null {
  const clean = (input: unknown): string | null => {
    if (typeof input !== 'string' && typeof input !== 'number') return null;
    const normalized = String(input).trim().toUpperCase();
    return /^[A-Z0-9]{2,20}$/.test(normalized) ? normalized : null;
  };
  const market = clean(value.symbol);
  const base = clean(value.counterAssetId);
  const quote = clean(value.baseAssetId);
  if (!market || !base || !quote) return null;
  // The SQL matcher normalizes Latin names only. Prefer enName; Persian faName
  // remains available in source_payload and must not be fed into that matcher.
  const name = typeof value.enName === 'string' && value.enName.trim() ? value.enName.trim() : null;
  return {
    market_symbol: market,
    base_symbol: base,
    quote_symbol: quote,
    asset_name: name?.slice(0, 120) ?? null,
    is_active: value.canBuy === true && value.canSell === true,
  };
}
