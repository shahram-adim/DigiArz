const DECIMAL = /^-?\d+(?:\.\d+)?$/;

export const KIFPOOL_HEADER_COINS_QUERY = "query headerCoins($search: String, $offset: Int, $limit: Int) {\n  coinList(offset: $offset, limit: $limit, query: $search) {\n    coins {\n      ...CoinCardCore\n      name\n      priceSellIRT\n      __typename\n    }\n    total\n    __typename\n  }\n}\n\nfragment CoinCardCore on CoinDetailType {\n  faName\n  smallImage\n  price\n  priceChangePercent\n  slug\n  nameId\n  symbol\n  __typename\n}";

export function parseJsonNumericTokensAsStrings(rawText) {
  if (typeof rawText !== "string") throw new TypeError("Provider response body must be text");
  let output = "";
  let index = 0;
  while (index < rawText.length) {
    const char = rawText[index];
    if (char === '"') {
      const start = index++;
      let escaped = false;
      while (index < rawText.length) {
        const current = rawText[index++];
        if (escaped) escaped = false;
        else if (current === "\\") escaped = true;
        else if (current === '"') break;
      }
      output += rawText.slice(start, index);
      continue;
    }
    if (char === "-" || /[0-9]/.test(char)) {
      const match = /-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?/.exec(rawText.slice(index));
      if (!match || match.index !== 0) throw new SyntaxError("Provider response contains an invalid JSON number");
      output += JSON.stringify(match[0]);
      index += match[0].length;
      continue;
    }
    output += char;
    index++;
  }
  return JSON.parse(output);
}

export function parseKifpoolGraphQLText(rawText) {
  return parseJsonNumericTokensAsStrings(rawText);
}

export function decimalStringOrNull(value, { positive = false, nonNegative = false } = {}) {
  if (value === null || value === undefined || value === "") return null;
  const input = String(value).trim();
  // Accept either plain digits or correctly grouped thousands separators;
  // never turn malformed grouping such as "1,2" into a different price.
  if (!/^-?(?:\d+|\d{1,3}(?:,\d{3})+)(?:\.\d+)?$/.test(input)) return null;
  const raw = input.replace(/,/g, "");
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


export function parseBit24PublicMarkets(payload, fetchedAt, matchedCatalog) {
  const data = payload?.data;
  const markets = data?.results;
  if (!Array.isArray(markets) || markets.length === 0) {
    throw new Error("Bit24 public markets response is missing data.results[]");
  }
  if (!Array.isArray(matchedCatalog)) {
    throw new Error("Bit24 uniquely matched active catalog is required");
  }
  const idsBySymbol = new Map();
  for (const asset of matchedCatalog) {
    const symbol = String(asset?.base_symbol ?? "").trim().toUpperCase();
    const id = String(asset?.coingecko_id ?? "").trim();
    if (!symbol || !id || asset?.match_status !== "matched" || asset?.is_active !== true) continue;
    if (!idsBySymbol.has(symbol)) idsBySymbol.set(symbol, new Set());
    idsBySymbol.get(symbol).add(id);
  }
  const approved = new Set([...idsBySymbol].filter(([, ids]) => ids.size === 1).map(([symbol]) => symbol));
  const rows = [];
  const seen = new Set();
  for (const market of markets) {
    const quote = String(market?.quote_coin?.symbol ?? market?.quote_coin_symbol ?? "").trim().toUpperCase();
    const base = String(market?.base_coin?.symbol ?? market?.base_coin_symbol ?? "").trim().toUpperCase();
    const active = market?.is_active;
    // Fail closed: an omitted or unknown activity flag is not proof that a market is tradable.
    if (quote !== "IRT" || !approved.has(base) || seen.has(base)
        || !(active === true || active === 1 || active === "1")) continue;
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
    if (parsed) { rows.push(parsed); seen.add(base); }
  }
  if (!rows.length) throw new Error("Bit24 public feed returned no uniquely matched active IRT markets");
  return rows;
}

export function hasWallexTradableMarket(stats) {
  if (!stats || typeof stats !== "object") return false;
  const bid = decimalStringOrNull(stats.bidPrice, { positive: true });
  const ask = decimalStringOrNull(stats.askPrice, { positive: true });
  const bidCount = String(stats.bidCount ?? "").trim();
  const askCount = String(stats.askCount ?? "").trim();
  if (bid === null || ask === null) return false;
  if (!/^[1-9]\d*$/.test(bidCount) || !/^[1-9]\d*$/.test(askCount)) return false;
  return true;
}

export function hasNobitexTradableOrderBook(payload, symbol, now = Date.now()) {
  if (payload?.status !== "ok") return false;
  const market = String(symbol ?? "").trim().toUpperCase();
  if (!/^[A-Z0-9]{2,20}IRT$/.test(market)) return false;
  const book = payload[market];
  const hasPositiveLevel = (levels) => Array.isArray(levels) && levels.some((level) =>
    Array.isArray(level) && level.length >= 2
      && decimalStringOrNull(level[0], { positive: true }) !== null
      && decimalStringOrNull(level[1], { positive: true }) !== null
  );
  if (!hasPositiveLevel(book?.bids) || !hasPositiveLevel(book?.asks)) return false;
  const updated = Number.parseInt(String(book.lastUpdate ?? ""), 10);
  if (!Number.isSafeInteger(updated) || updated <= 0) return false;
  return updated <= now + 30000 && now - updated <= 120000;
}

export function parseKifpoolCoins(payload, matchedCatalog, fetchedAt) {
  const coins = payload?.data?.coinList?.coins;
  if (!Array.isArray(coins) || payload?.errors?.length) {
    throw new Error("Kifpool returned an invalid persisted GraphQL response");
  }
  if (!Array.isArray(matchedCatalog)) throw new Error("Kifpool matched-asset catalog is unavailable");
  const sourceSymbols = new Set(coins.map(coin => String(coin?.symbol ?? "").trim().toUpperCase()).filter(Boolean));
  const idsBySymbol = new Map();
  for (const asset of matchedCatalog) {
    const symbol = String(asset?.base_symbol ?? "").trim().toUpperCase();
    const id = String(asset?.coingecko_id ?? "").trim();
    if (!symbol || !id || asset?.match_status !== "matched" || !sourceSymbols.has(symbol)) continue;
    if (!idsBySymbol.has(symbol)) idsBySymbol.set(symbol, new Set());
    idsBySymbol.get(symbol).add(id);
  }
  // A ticker symbol is not a canonical identity: reject symbols mapped to
  // multiple CoinGecko IDs, even when every catalog row says "matched".
  const matchedSymbols = new Set(
    [...idsBySymbol].filter(([, ids]) => ids.size === 1).map(([symbol]) => symbol),
  );
  if (!matchedSymbols.size) {
    throw new Error("Kifpool returned no valid prices for uniquely matched catalog assets");
  }

  // The live GraphQL Float values exhibit binary-float artifacts and Kifpool
  // publishes no verified per-market tick-size/decimal contract for priceSellIRT.
  // Preserve the raw response for diagnostics, but never publish unverified prices.
  throw new Error(
    "Kifpool price feed blocked: priceSellIRT precision/tick-size contract is unverified"
  );
}


// Fail closed: the SECURITY DEFINER RPC returns a JSON boolean.
export function isSuperAdminRpcResult(httpOk, payload) {
  return httpOk === true && payload === true;
}
