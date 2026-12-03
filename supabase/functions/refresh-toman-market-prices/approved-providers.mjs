const DECIMAL = /^-?\\d+(?:\\.\\d+)?$/;

export function parseKifpoolGraphQLText(rawText) {
  if (typeof rawText !== "string") throw new TypeError("Kifpool response body must be text");
  let output = "";
  let index = 0;
  while (index < rawText.length) {
    if (rawText[index] !== '"') {
      output += rawText[index++];
      continue;
    }

    const start = index++;
    let escaped = false;
    while (index < rawText.length) {
      const char = rawText[index++];
      if (escaped) {
        escaped = false;
      } else if (char === "\\\\") {
        escaped = true;
      } else if (char === '"') {
        break;
      }
    }
    const stringToken = rawText.slice(start, index);
    let decoded;
    try { decoded = JSON.parse(stringToken); }
    catch { throw new SyntaxError("Kifpool response contains an invalid JSON string token"); }

    let cursor = index;
    while (cursor < rawText.length && /\\s/.test(rawText[cursor])) cursor++;
    if (decoded === "priceSellIRT" && rawText[cursor] === ":") {
      cursor++;
      while (cursor < rawText.length && /\\s/.test(rawText[cursor])) cursor++;
      output += stringToken + rawText.slice(index, cursor);
      if (rawText[cursor] === "-" || /[0-9]/.test(rawText[cursor] ?? "")) {
        const numberMatch = /-?(?:0|[1-9]\\d*)(?:\\.\\d+)?(?:[eE][+-]?\\d+)?/.exec(rawText.slice(cursor));
        if (!numberMatch || numberMatch.index !== 0) throw new SyntaxError("Kifpool priceSellIRT is not a valid JSON number");
        output += JSON.stringify(numberMatch[0]);
        index = cursor + numberMatch[0].length;
      } else {
        index = cursor;
      }
    } else {
      output += stringToken;
    }
  }
  return JSON.parse(output);
}

export function decimalStringOrNull(value, { positive = false, nonNegative = false } = {}) {
  if (value === null || value === undefined || value === "") return null;
  const raw = String(value).trim().replace(/,/g, "");
  if (!DECIMAL.test(raw)) return null;
  const normalized = raw.replace(/^(-?)0+(?=\d)/, "$1");
  if (positive && (normalized.startsWith("-") || !/[1-9]/.test(normalized))) return null;
  if (nonNegative && normalized.startsWith("-") && !/^(-0(?:\.0*)?)$/.test(normalized)) return null;
  return normalized;
}

export function rialToTomanString(value) {
  const decimal = decimalStringOrNull(value, { positive: true });
  if (decimal === null) return null;
  const negative = decimal.startsWith("-");
  const unsigned = negative ? decimal.slice(1) : decimal;
  const [whole, fraction = ""] = unsigned.split(".");
  const shifted = whole.length > 1
    ? whole.slice(0, -1) + "." + whole.slice(-1) + fraction
    : "0." + whole + fraction;
  const result = shifted.replace(/\.0+$/, "").replace(/(\.\d*?)0+$/, "$1").replace(/\.$/, "");
  return (negative ? "-" : "") + result;
}

function marketRows(payload) {
  if (Array.isArray(payload)) return payload;
  if (Array.isArray(payload?.data?.results)) return payload.data.results;
  for (const key of ["results", "data", "markets"]) {
    if (Array.isArray(payload?.[key])) return payload[key];
  }
  return [];
}

export function parseBit24ActiveMarkets(payload) {
  const assets = payload?.data?.asset;
  if (payload?.success !== true || !Array.isArray(assets) || !assets.length) {
    throw new Error("Bit24 authenticated assets response is missing data.asset[]");
  }
  const active = new Set();
  for (const asset of assets) {
    if (!Array.isArray(asset?.markets)) continue;
    for (const market of asset.markets) {
      const base = String(market?.base_coin_symbol ?? "").trim().toUpperCase();
      const quote = String(market?.quote_coin_symbol ?? "").trim().toUpperCase();
      const enabled = market?.is_active === 1 || market?.is_active === "1" || market?.is_active === true;
      if (enabled && /^[A-Z0-9]{2,20}$/.test(base) && quote === "IRT") active.add(base + ":IRT");
    }
  }
  if (!active.size) throw new Error("Bit24 authenticated assets response contains no active IRT markets");
  return active;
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

export function parseBit24Markets(payload, fetchedAt, activeMarkets) {
  const markets = marketRows(payload);
  if (!markets.length) throw new Error("Bit24 returned no market rows");
  if (!(activeMarkets instanceof Set)) throw new Error("Bit24 authoritative active-market set is required");
  const rows = [];
  for (const market of markets) {
    const quote = String(market?.quote_coin_symbol ?? market?.quote_coin?.symbol ?? "").trim().toUpperCase();
    const baseSymbol = String(market?.base_coin_symbol ?? market?.base_coin?.symbol ?? "").trim().toUpperCase();
    if (quote !== "IRT" || !activeMarkets.has(baseSymbol + ":IRT")) continue;
    const stats = market?.market_24h_information ?? {};
    const parsed = row("bit24", market?.base_coin_symbol ?? market?.base_coin?.symbol,
      market?.each_price ?? market?.last_price ?? stats?.last_price, fetchedAt, {
      change: market?.change_24hr ?? market?._24h_change ?? stats?.change_percent,
      volume: market?.quote_coin_volume ?? stats?.quote_volume,
      high: market?.max_price ?? stats?.max_price,
      low: market?.min_price ?? stats?.min_price,
      nameFa: market?.base_coin_fa_name ?? market?.base_coin?.fa_name,
      nameEn: market?.base_coin_name ?? market?.base_coin?.name,
    });
    if (parsed) rows.push(parsed);
  }
  if (!rows.length) throw new Error("Bit24 returned no valid active IRT-quoted crypto markets");
  return rows;
}


export function parseBit24PublicMarkets(payload, fetchedAt) {
  const data = payload?.data;
  const markets = data?.results;
  if (!Array.isArray(markets) || markets.length === 0) {
    throw new Error("Bit24 public markets response is missing data.results[]");
  }
  const rows = [];
  for (const market of markets) {
    const quote = String(market?.quote_coin?.symbol ?? market?.quote_coin_symbol ?? "").trim().toUpperCase();
    const base = String(market?.base_coin?.symbol ?? market?.base_coin_symbol ?? "").trim().toUpperCase();
    const active = market?.is_active;
    if (quote !== "IRT" || !base || active === false || active === 0 || active === "0") continue;
    const stats = market?.market_24h_information ?? {};
    const parsed = row("bit24", base,
      market?.each_price ?? market?.last_price ?? stats?.last_price, fetchedAt, {
        change: market?.change_24hr ?? market?._24h_change ?? stats?.change_percent,
        volume: market?.quote_coin_volume ?? stats?.quote_volume,
        high: market?.max_price ?? stats?.max_price,
        low: market?.min_price ?? stats?.min_price,
        nameFa: market?.base_coin_fa_name ?? market?.base_coin?.fa_name,
        nameEn: market?.base_coin_name ?? market?.base_coin?.name,
      });
    if (parsed) rows.push(parsed);
  }
  if (!rows.length) throw new Error("Bit24 public feed returned no valid active IRT markets");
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


// Fail closed: the SECURITY DEFINER RPC returns a JSON boolean.
export function isSuperAdminRpcResult(httpOk, payload) {
  return httpOk === true && payload === true;
}
