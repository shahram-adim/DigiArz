const DECIMAL = /^-?\d+(?:\.\d+)?$/;

export function decimalStringOrNull(value, { positive = false, nonNegative = false } = {}) {
  if (value === null || value === undefined || value === "") return null;
  const raw = String(value).trim().replace(/,/g, "");
  if (!DECIMAL.test(raw)) return null;
  const normalized = raw.replace(/^(-?)0+(?=\d)/, "$1");
  if (positive && !/[1-9]/.test(normalized)) return null;
  if (nonNegative && normalized.startsWith("-") && !/^(-0(?:\.0*)?)$/.test(normalized)) return null;
  return normalized;
}

export function rialToTomanString(value) {
  const decimal = decimalStringOrNull(value, { positive: true });
  if (decimal === null) return null;
  const negative = decimal.startsWith("-");
  const unsigned = negative ? decimal.slice(1) : decimal;
  const [whole, fraction = ""] = unsigned.split(".");
  const digits = (whole + fraction).replace(/^0+(?=\d)/, "");
  const shifted = digits.length <= 1 ? "0." + "0".repeat(1 - digits.length) + digits : digits.slice(0, -1) + "." + digits.slice(-1);
  const [outWhole, outFraction = ""] = shifted.split(".");
  const result = outWhole + (outFraction ? "." + outFraction : "");
  return (negative ? "-" : "") + result;
}

function marketRows(payload) {
  if (Array.isArray(payload)) return payload;
  for (const key of ["results", "data", "markets"]) {
    if (Array.isArray(payload?.[key])) return payload[key];
  }
  return [];
}

function row(exchange, symbol, price, fetchedAt, fields = {}) {
  const asset = String(symbol ?? "").trim().toUpperCase();
  const priceToman = decimalStringOrNull(price, { positive: true });
  if (!/^[A-Z0-9]{2,20}$/.test(asset) || priceToman === null) return null;
  return {
    exchange,
    asset_symbol: asset,
    quote_currency: "TOMAN",
    price_toman: priceToman,
    bid_toman: null,
    ask_toman: null,
    high_24h_toman: decimalStringOrNull(fields.high, { positive: true }),
    low_24h_toman: decimalStringOrNull(fields.low, { positive: true }),
    change_24h_pct: decimalStringOrNull(fields.change),
    volume_24h_toman: decimalStringOrNull(fields.volume, { nonNegative: true }),
    asset_name_fa: fields.nameFa || asset,
    asset_name_en: fields.nameEn || asset,
    fetched_at: fetchedAt,
  };
}

export function parseBit24Markets(payload, fetchedAt) {
  const markets = marketRows(payload);
  if (!markets.length) throw new Error("Bit24 returned no market rows");
  const rows = [];
  for (const market of markets) {
    const quote = String(market?.quote_coin_symbol ?? "").trim().toUpperCase();
    if (quote !== "IRT") continue;
    if (market?.is_active !== undefined && ![1, true, "1", "true"].includes(market.is_active)) continue;
    const price = market?.each_price ?? market?.last_price;
    const parsed = row("bit24", market?.base_coin_symbol, price, fetchedAt, {
      change: market?.change_24hr ?? market?._24h_change,
      volume: market?.quote_coin_volume,
      nameFa: market?.base_coin_fa_name,
      nameEn: market?.base_coin_name,
    });
    if (parsed) rows.push(parsed);
  }
  if (!rows.length) throw new Error("Bit24 returned no valid active IRT-quoted crypto markets");
  return rows;
}

export function parseKifpoolCoins(payload, matchedCatalog, fetchedAt) {
  const coins = payload?.data?.coinList?.coins;
  if (!Array.isArray(coins) || payload?.errors?.length) {
    throw new Error("Kifpool returned an invalid persisted GraphQL response");
  }
  if (!Array.isArray(matchedCatalog)) throw new Error("Kifpool matched-asset catalog is unavailable");
  const bySymbol = new Map();
  const ambiguous = new Set();
  for (const asset of matchedCatalog) {
    const symbol = String(asset?.base_symbol ?? "").trim().toUpperCase();
    const id = String(asset?.coingecko_id ?? "").trim();
    if (!symbol || !id || asset?.match_status !== "matched") continue;
    if (bySymbol.has(symbol) && bySymbol.get(symbol) !== id) ambiguous.add(symbol);
    else bySymbol.set(symbol, id);
  }
  const rows = [];
  for (const coin of coins) {
    const symbol = String(coin?.symbol ?? "").trim().toUpperCase();
    if (!symbol || ambiguous.has(symbol) || !bySymbol.has(symbol)) continue;
    const parsed = row("kifpool", symbol, coin?.priceSellIRT, fetchedAt, {
      change: coin?.priceChangePercent,
      nameFa: coin?.faName ?? coin?.nameFa,
      nameEn: coin?.name ?? coin?.title,
    });
    if (parsed) rows.push(parsed);
  }
  if (!rows.length) throw new Error("Kifpool returned no valid prices for uniquely matched catalog assets");
  return rows;
}
