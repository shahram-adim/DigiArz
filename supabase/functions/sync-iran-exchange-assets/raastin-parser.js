export function extractRaastinMarkets(payload, sourceUrl) {
  const found = [];
  const seen = new Set();
  const walk = (value, depth = 0) => {
    if (!value || typeof value !== 'object' || depth > 7 || seen.has(value)) return;
    seen.add(value);
    if (Array.isArray(value)) {
      for (const item of value.slice(0, 10000)) walk(item, depth + 1);
      return;
    }
    const row = value;
    if (typeof row.name === 'string' && typeof row.asset === 'string' && typeof row.base_asset === 'string') {
      found.push(row);
      return;
    }
    for (const child of Object.values(row)) walk(child, depth + 1);
  };
  walk(payload);
  const out = new Map();
  for (const row of found) {
    const market = row.name.trim().toUpperCase();
    const base = row.asset.trim().toUpperCase();
    const quote = row.base_asset.trim().toUpperCase();
    if (!/^[A-Z0-9_-]{2,40}$/.test(market) || !/^[A-Z0-9]{2,20}$/.test(base) || !/^[A-Z0-9]{2,20}$/.test(quote)) continue;
    // Raastin documents enable as the market active flag; unknown values stay inactive.
    const enabled = row.enable === true || row.enable === 1 || String(row.enable).trim().toLowerCase() === 'true' || String(row.enable).trim() === '1';
    out.set(market, {
      exchange: 'raastin', market_symbol: market, base_symbol: base, quote_symbol: quote,
      asset_name: typeof row.fa_name === 'string' ? row.fa_name.slice(0, 120) : typeof row.asset_name === 'string' ? row.asset_name.slice(0, 120) : null,
      source_url: sourceUrl, source_payload: row, is_active: enabled,
    });
  }
  return [...out.values()];
}
