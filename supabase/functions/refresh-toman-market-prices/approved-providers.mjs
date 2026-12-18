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
    bid_toman: decimalStringOrNull(fields.bid, { positive: true }),
    ask_toman: decimalStringOrNull(fields.ask, { positive: true }),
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

function compareDecimalStrings(left, right) {
  const normalize = (value) => {
    const [whole, fraction = ""] = value.split(".");
    return { whole: whole.replace(/^0+(?=\d)/, ""), fraction };
  };
  const a = normalize(left), b = normalize(right);
  if (a.whole.length !== b.whole.length) return a.whole.length < b.whole.length ? -1 : 1;
  if (a.whole !== b.whole) return a.whole < b.whole ? -1 : 1;
  const width = Math.max(a.fraction.length, b.fraction.length);
  const af = a.fraction.padEnd(width, "0"), bf = b.fraction.padEnd(width, "0");
  return af === bf ? 0 : af < bf ? -1 : 1;
}

export function parseBit24OrderBook(payload) {
  const book = payload?.data;
  if (!book || !Array.isArray(book.buy_orders) || !Array.isArray(book.sell_orders)
      || book.buy_orders.length === 0 || book.sell_orders.length === 0) {
    throw new Error("Bit24 order book requires non-empty buy_orders[] and sell_orders[]");
  }
  const parseSide = (levels, side) => levels.map((level, index) => {
    const price = decimalStringOrNull(level?.price, { positive: true });
    const amount = decimalStringOrNull(level?.amount, { positive: true });
    if (price === null || amount === null) {
      throw new Error(`Bit24 ${side} level ${index} has an invalid positive price or amount`);
    }
    return { price, amount };
  });
  const bids = parseSide(book.buy_orders, "buy");
  const asks = parseSide(book.sell_orders, "sell");
  // The adapter treats level zero as best; reject unordered books rather than
  // silently selecting a non-best quote.
  for (let index = 1; index < bids.length; index += 1) {
    if (compareDecimalStrings(bids[index - 1].price, bids[index].price) < 0) {
      throw new Error("Bit24 buy_orders must be sorted by descending price");
    }
  }
  for (let index = 1; index < asks.length; index += 1) {
    if (compareDecimalStrings(asks[index - 1].price, asks[index].price) > 0) {
      throw new Error("Bit24 sell_orders must be sorted by ascending price");
    }
  }
  if (compareDecimalStrings(bids[0].price, asks[0].price) >= 0) {
    throw new Error("Bit24 best bid must be strictly below best ask");
  }
  return {
    bids,
    asks,
    bestBid: bids[0],
    bestAsk: asks[0],
    // Bit24 fixture exposes no exchange timestamp or tick-size metadata.
    freshnessVerified: false,
    tickSizeVerified: false,
  };
}

export function parseBitpinTomanMarkets(marketsPayload, tickersPayload, orderbooksBySymbol, matchedCatalog, fetchedAt, now = Date.now()) {
  const markets = marketsPayload?.status === 200 && Array.isArray(marketsPayload?.body)
    ? marketsPayload.body : null;
  const tickers = tickersPayload?.status === 200 && Array.isArray(tickersPayload?.body)
    ? tickersPayload.body : null;
  if (!markets?.length || !tickers || !orderbooksBySymbol || typeof orderbooksBySymbol !== "object") {
    throw new Error("Bitpin public markets, tickers, or order books are unavailable");
  }
  if (!Array.isArray(matchedCatalog)) throw new Error("Bitpin uniquely matched active catalog is required");
  const idsBySymbol = new Map();
  for (const asset of matchedCatalog) {
    const symbol = String(asset?.base_symbol ?? "").trim().toUpperCase();
    const id = String(asset?.coingecko_id ?? "").trim();
    if (!symbol || !id || asset?.match_status !== "matched" || asset?.is_active !== true) continue;
    if (!idsBySymbol.has(symbol)) idsBySymbol.set(symbol, new Set());
    idsBySymbol.get(symbol).add(id);
  }
  const approved = new Set([...idsBySymbol].filter(([, ids]) => ids.size === 1).map(([symbol]) => symbol));
  const tickersBySymbol = new Map();
  for (const ticker of tickers) {
    const tickerSymbol = String(ticker?.symbol ?? "").toUpperCase();
    if (!tickerSymbol) continue;
    if (!tickersBySymbol.has(tickerSymbol)) tickersBySymbol.set(tickerSymbol, []);
    tickersBySymbol.get(tickerSymbol).push(ticker);
  }
  // A symbol must resolve to exactly one ticker; never silently choose one duplicate.
  const tickerBySymbol = new Map(
    [...tickersBySymbol].filter(([, matches]) => matches.length === 1).map(([symbol, matches]) => [symbol, matches[0]]),
  );
  // Duplicate public market rows are ambiguous even when they carry the same symbol.
  // Exclude every duplicate rather than silently accepting whichever row appears first.
  const marketCountsBySymbol = new Map();
  for (const market of markets) {
    const symbol = String(market?.symbol ?? "").toUpperCase();
    if (/^[A-Z0-9]{2,20}_IRT$/.test(symbol)) {
      marketCountsBySymbol.set(symbol, (marketCountsBySymbol.get(symbol) ?? 0) + 1);
    }
  }
  const rows = [];
  const seen = new Set();
  for (const market of markets) {
    const symbol = String(market?.symbol ?? "").toUpperCase();
    const match = /^([A-Z0-9]{2,20})_IRT$/.exec(symbol);
    if (!match || marketCountsBySymbol.get(symbol) !== 1 || market?.base !== match[1] || market?.quote !== "IRT" || !approved.has(match[1])
        || market?.tradable !== true || market?.suspended !== false
        || !Number.isInteger(market?.price_precision) || market.price_precision < 0 || market.price_precision > 18) continue;
    const asset = match[1];
    if (seen.has(asset)) continue;
    const ticker = tickerBySymbol.get(symbol);
    const price = decimalStringOrNull(ticker?.price, { positive: true });
    if (price === null || (price.split(".")[1] ?? "").length > market.price_precision) continue;
    const timestamp = Number(ticker?.timestamp);
    if (!Number.isFinite(timestamp) || timestamp <= 0
        || timestamp * 1000 > now + 30000 || now - timestamp * 1000 > 120000) continue;
    const bookPayload = orderbooksBySymbol[symbol];
    const book = bookPayload?.status === 200 ? bookPayload.body : null;
    const validLevel = (level) => Array.isArray(level) && level.length >= 2
      && decimalStringOrNull(level[0], { positive: true }) !== null
      && decimalStringOrNull(level[1], { positive: true }) !== null
      && (String(level[0]).split(".")[1] ?? "").length <= market.price_precision
      && (Number.isInteger(market.base_amount_precision)
        ? (String(level[1]).split(".")[1] ?? "").length <= market.base_amount_precision : false);
    // Fail closed if the exchange's best (first) level is malformed; do not skip it and promote a worse level.
    const bids = Array.isArray(book?.bids) && book.bids.length && validLevel(book.bids[0]) ? [book.bids[0]] : [];
    const asks = Array.isArray(book?.asks) && book.asks.length && validLevel(book.asks[0]) ? [book.asks[0]] : [];
    if (!bids.length || !asks.length) continue;
    const bestBid = decimalStringOrNull(bids[0][0], { positive: true });
    const bestAsk = decimalStringOrNull(asks[0][0], { positive: true });
    if (bestBid === null || bestAsk === null || compareDecimalStrings(bestBid, bestAsk) >= 0) continue;
    const parsed = row("bitpin", asset, price, fetchedAt, {
      bid: bestBid,
      ask: bestAsk,
      high: ticker?.high,
      low: ticker?.low,
    });
    if (parsed) { rows.push(parsed); seen.add(asset); }
  }
  if (!rows.length) throw new Error("Bitpin returned no fresh, active, two-sided IRT markets");
  return rows;
}

export function hasWallexTradableMarket(stats) {
  if (!stats || typeof stats !== "object") return false;
  const bid = decimalStringOrNull(stats.bidPrice, { positive: true });
  const ask = decimalStringOrNull(stats.askPrice, { positive: true });
  const bidCount = String(stats.bidCount ?? "").trim();
  const askCount = String(stats.askCount ?? "").trim();
  if (bid === null || ask === null || compareDecimalStrings(bid, ask) >= 0) return false;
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
