export type OkexSpotPair = {
  market_symbol: string;
  base_symbol: string;
  quote_symbol: string;
  is_active: boolean;
};

/**
 * Parse the official OK-EX Spot public-pairs response.
 * The official example uses symbol=BTCUSDT, base=BTC, quote=USDT.
 * Preserve the provider's exact symbol spelling; the separate books endpoint
 * examples disagree between BTCUSDT and BTC-USDT, so do not synthesize it.
 */
export function parseOkexSpotPair(value: Record<string, unknown>): OkexSpotPair | null {
  const cleanAsset = (input: unknown): string | null => {
    if (typeof input !== "string" && typeof input !== "number") return null;
    const normalized = String(input).trim().toUpperCase();
    return /^[A-Z0-9]{2,20}$/.test(normalized) ? normalized : null;
  };
  const rawSymbol = value.symbol;
  if (typeof rawSymbol !== "string") return null;
  const symbol = rawSymbol.trim().toUpperCase();
  if (!/^[A-Z0-9_-]{2,40}$/.test(symbol)) return null;

  const base = cleanAsset(value.base);
  const quote = cleanAsset(value.quote);
  if (!base || !quote || base === quote) return null;

  return {
    market_symbol: symbol,
    base_symbol: base,
    quote_symbol: quote,
    // The docs expose isTrade as the market trade-enabled flag.
    // Missing/non-boolean values are not affirmative evidence.
    is_active: value.isTrade === true,
  };
}
