export type RaastinMarket = {
  market_symbol: string;
  base_symbol: string;
  quote_symbol: string;
  is_active: boolean;
};

/** Parse the documented public Raastin market schema.
 * name = market symbol, asset = traded asset, base_asset = quote asset.
 * A market is active only when the documented enable flag is explicitly true.
 */
export function parseRaastinMarket(value: Record<string, unknown>): RaastinMarket | null {
  const clean = (input: unknown): string | null => {
    if (typeof input !== "string" && typeof input !== "number") return null;
    const normalized = String(input).trim().toUpperCase();
    return /^[A-Z0-9]{2,20}$/.test(normalized) ? normalized : null;
  };
  const market = clean(value.name);
  const base = clean(value.asset);
  const quote = clean(value.base_asset);
  if (!market || !base || !quote) return null;
  return {
    market_symbol: market,
    base_symbol: base,
    quote_symbol: quote,
    is_active: value.enable === true,
  };
}
