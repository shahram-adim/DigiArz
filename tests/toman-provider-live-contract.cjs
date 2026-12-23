const assert = require("node:assert/strict");

async function request(url, init, label, parseBody = JSON.parse) {
  let response;
  let lastError;
  // Public exchange APIs can briefly stall; retry one read-only probe once.
  for (let attempt = 0; attempt < 2; attempt++) {
    try {
      response = await fetch(url, { ...init, signal: AbortSignal.timeout(30000) });
      break;
    } catch (error) {
      lastError = error;
      if (attempt === 1) throw new Error(`${label} network probe failed after one retry: ${String(error?.name ?? "Error")}: ${String(error?.message ?? error).slice(0, 240)}`);
    }
  }
  if (!response) throw lastError ?? new Error(`${label} returned no response`);
  const body = await response.text();
  if (!response.ok) {
    throw new Error(`${label} HTTP ${response.status}: ${body.slice(0, 500)}`);
  }
  let payload;
  try { payload = parseBody(body); }
  catch { throw new Error(`${label} returned non-JSON response: ${body.slice(0, 300)}`); }
  return payload;
}

(async () => {
  const { parseBit24OrderBook, parseBitpinTomanMarkets } = await import('../supabase/functions/refresh-toman-market-prices/approved-providers.mjs');
  const bit24Endpoint = "https://pro.bit24.cash/api/v3/markets";
  const bit24First = await request(bit24Endpoint + "?per_page=100&page=1", {}, "Bit24 public markets page 1");
  assert.ok(Array.isArray(bit24First?.data?.results), "Bit24 public data.results missing");
  const bit24LastPage = Number.parseInt(String(bit24First.data.last_page ?? ""), 10);
  const bit24Total = Number.parseInt(String(bit24First.data.total_data ?? ""), 10);
  assert.ok(Number.isInteger(bit24LastPage) && bit24LastPage >= 1 && bit24LastPage <= 20,
    "Bit24 public last_page metadata invalid");
  assert.ok(Number.isInteger(bit24Total) && bit24Total >= bit24First.data.results.length,
    "Bit24 public total_data metadata invalid");
  const bit24Rest = await Promise.all(Array.from({ length: bit24LastPage - 1 }, async (_, index) => {
    const pageNumber = index + 2;
    const page = await request(bit24Endpoint + "?per_page=100&page=" + pageNumber, {},
      "Bit24 public markets page " + pageNumber);
    assert.ok(Array.isArray(page?.data?.results)
      && Number.parseInt(String(page?.data?.current_page ?? ""), 10) === pageNumber,
      "Bit24 public page pagination contract mismatch");
    return page.data.results;
  }));
  const bit24Markets = [...bit24First.data.results, ...bit24Rest.flat()];
  assert.equal(bit24Markets.length, bit24Total, "Bit24 public page count differs from total_data");
  const bit24PricedIrt = bit24Markets.filter(market =>
    String(market?.quote_coin?.symbol ?? market?.quote_coin_symbol ?? "").toUpperCase() === "IRT"
    && /^[0-9]+(?:[.][0-9]+)?$/.test(String(market?.each_price ?? market?.last_price ?? market?.market_24h_information?.last_price ?? ""))
    && /[1-9]/.test(String(market?.each_price ?? market?.last_price ?? market?.market_24h_information?.last_price ?? ""))
  );
  assert.ok(bit24PricedIrt.length > 0, "Bit24 public feed has no priced IRT market records");
  const bit24PricedIrtSymbols = [...new Set(bit24PricedIrt.map(market =>
    String(market?.base_coin?.symbol ?? market?.base_coin_symbol ?? "").trim().toUpperCase()
  ).filter(Boolean))].sort();
  const bit24ActivityFlags = [...new Set(bit24PricedIrt.map(market =>
    market?.is_active === undefined ? "missing" : JSON.stringify(market.is_active)
  ))].sort();
  console.log("Bit24 priced IRT symbols (activity not inferred):", JSON.stringify(bit24PricedIrtSymbols));
  console.log("Bit24 activity flag values:", JSON.stringify(bit24ActivityFlags));
  console.log("Bit24 priced IRT market counts:", JSON.stringify({ rows: bit24PricedIrt.length, unique_symbols: bit24PricedIrtSymbols.length, duplicate_rows: bit24PricedIrt.length - bit24PricedIrtSymbols.length }));
  const bit24Scales = bit24PricedIrt.map(market =>
    String(market?.each_price ?? market?.last_price ?? market?.market_24h_information?.last_price ?? "").split(".")[1]?.length ?? 0
  );
  const bit24Significant = bit24PricedIrt.map(market =>
    (String(market?.each_price ?? market?.last_price ?? market?.market_24h_information?.last_price ?? "").split(".")[1] ?? "").replace(/0+$/, "").length
  );
  console.log(`Bit24 public precision audit: max_fractional_digits=${Math.max(...bit24Scales)}; raw_over_10=${bit24Scales.filter(scale => scale > 10).length}; significant_over_10=${bit24Significant.filter(scale => scale > 10).length}; priced_irt_markets=${bit24PricedIrt.length}`);
  console.log("Bit24 public catalog read PASS (tradability NOT PROVEN: activity flag missing; two-sided book and tick-size contract unverified): no API key; pages=" + bit24LastPage + "; markets=" + bit24Markets.length);

  // Independently probe a public IRT L2 book. This validates current response
  // shape and exact decimal strings only; it does not prove tick size/freshness.
  const bit24Book = await request(
    "https://pro.bit24.cash/api/v3/markets/BTC-IRT/order-books",
    {},
    "Bit24 public BTC-IRT order book"
  );
  try {
    const parsedBit24Book = parseBit24OrderBook(bit24Book);
    assert.ok(parsedBit24Book.bids.length > 0 && parsedBit24Book.asks.length > 0,
      "Bit24 live BTC-IRT order book must expose both sides");
    assert.equal(parsedBit24Book.freshnessVerified, false);
    assert.equal(parsedBit24Book.tickSizeVerified, false);
    console.log("Bit24 live BTC-IRT order-book contract PASS (exact strings, both sides, ordered levels, uncrossed; freshness/tick size unverified):",
      JSON.stringify({
        bids: parsedBit24Book.bids.length,
        asks: parsedBit24Book.asks.length,
        bestBid: parsedBit24Book.bestBid.price,
        bestAsk: parsedBit24Book.bestAsk.price,
        freshnessVerified: parsedBit24Book.freshnessVerified,
        tickSizeVerified: parsedBit24Book.tickSizeVerified
      }));
  } catch (error) {
    // A transient crossed/invalid live book blocks Bit24 activation, but must
    // not hide independent Kifpool/Bitpin probes or fail deterministic CI.
    console.log("Bit24 live BTC-IRT order-book probe BLOCKED (no activation; deterministic parser remains fail-closed):",
      String(error?.message ?? error).slice(0, 300));
  }
  if (process.env.BIT24_API_KEY) {
    console.log("Bit24 optional authenticated wallet endpoint configured; not required for public market prices.");
  } else {
    console.log("Bit24 authenticated account endpoint not configured; public market feed remains independently validated.");
  }

  // Official Kifpool REST quickstart documents public ticker prices as decimal strings.
  // Probe both the likely Toman quote and the documented USDT example without
  // making either endpoint a hard dependency until its live contract is verified.
  for (const symbol of ["BTCIRT", "BTCUSDT"]) {
    try {
      const response = await fetch("https://api.kifpool.io/v2/market/ticker?symbol=" + encodeURIComponent(symbol), {
        headers: { accept: "application/json", "user-agent": "DigiArz-readonly-contract-check/1.0" },
        signal: AbortSignal.timeout(10000)
      });
      const body = await response.text();
      let payload = null;
      try { payload = JSON.parse(body); } catch {}
      const exactStringPrice = typeof payload?.price === "string"
        && /^\d+(?:\.\d+)?$/.test(payload.price);
      console.log("Kifpool REST ticker probe:", JSON.stringify({
        symbol, http_status: response.status, exact_string_price: exactStringPrice,
        price_sample: exactStringPrice ? payload.price : null,
        response_keys: payload && typeof payload === "object" ? Object.keys(payload) : []
      }));
    } catch (error) {
      console.log("Kifpool REST ticker probe unavailable:", JSON.stringify({ symbol, error: String(error?.name ?? "Error"), message: String(error?.message ?? "").slice(0, 240), cause_code: String(error?.cause?.code ?? "").slice(0, 80), cause_message: String(error?.cause?.message ?? "").slice(0, 160) }));
    }
  }

  const { KIFPOOL_HEADER_COINS_QUERY, parseKifpoolGraphQLText } = await import('../supabase/functions/refresh-toman-market-prices/approved-providers.mjs');
  const kifpoolBody = {
    operationName: "headerCoins",
    variables: { search: "", offset: 0, limit: 2000 },
    extensions: {
      persistedQuery: {
        version: 1,
        sha256Hash: "bb149e99c1d2da2ca162085286128da78a9bd3936198e47e28028e20961f6f3c"
      }
    }
  };
  const kifpoolRequest = body => request(
    "https://kifpool.me/api/graphql",
    {
      method: "POST",
      headers: {
        accept: "application/json",
        "content-type": "application/json",
        origin: "https://kifpool.me",
        referer: "https://kifpool.me/markets",
        "user-agent": "DigiArz-readonly-contract-check/1.0"
      },
      body: JSON.stringify(body)
    },
    "Kifpool headerCoins GraphQL",
    parseKifpoolGraphQLText
  );
  let kifpool = await kifpoolRequest(kifpoolBody);
  if ((kifpool?.errors ?? []).some(error => error?.extensions?.code === "PERSISTED_QUERY_NOT_FOUND")) {
    kifpool = await kifpoolRequest({ ...kifpoolBody, query: KIFPOOL_HEADER_COINS_QUERY });
  }
  assert.ok(!Array.isArray(kifpool?.errors) || kifpool.errors.length === 0,
    `Kifpool GraphQL errors after APQ retry: ${JSON.stringify(kifpool?.errors ?? []).slice(0, 500)}`);
  console.log("Kifpool live fields:", JSON.stringify({ topLevelKeys: Object.keys(kifpool || {}), dataKeys: Object.keys(kifpool?.data || {}), coinListKeys: Object.keys(kifpool?.data?.coinList || {}), errors: kifpool?.errors }));
  const coins = kifpool?.data?.coinList?.coins;
  assert.ok(Array.isArray(coins) && coins.length > 0, "Kifpool data.coinList.coins is missing or empty");
  const priced = coins.filter((coin) => /^\d+(?:\.\d+)?$/.test(String(coin?.priceSellIRT ?? "")));
  assert.ok(priced.length > 0, "Kifpool coins do not expose decimal-string priceSellIRT");
  const kifpoolDecimals = priced.map(coin => ({ symbol: String(coin?.symbol ?? ""), value: String(coin.priceSellIRT), fraction: String(coin.priceSellIRT).split(".")[1] ?? "" }));
  const kifpoolScales = kifpoolDecimals.map(item => item.fraction.length);
  const significantScales = kifpoolDecimals.map(item => item.fraction.replace(/0+$/, "").length);
  const overScaleSamples = kifpoolDecimals.filter(item => item.fraction.length > 10).slice(0, 12).map(({ symbol, value }) => ({ symbol, value }));
  console.log(`Kifpool price precision audit: max_fractional_digits=${Math.max(...kifpoolScales)}; raw_over_10=${kifpoolScales.filter(scale => scale > 10).length}; max_nontrailing_fractional_digits=${Math.max(...significantScales)}; significant_over_10=${significantScales.filter(scale => scale > 10).length}; sampled_prices=${kifpoolScales.length}`);
  console.log("Kifpool >10-digit raw price samples:", JSON.stringify(overScaleSamples));

  // Optional read-only join against the active, uniquely matched Production catalog.
  // This is deliberately skipped when the GitHub Actions secrets are not configured.
  const supabaseUrl = process.env.SUPABASE_URL;
  const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (supabaseUrl && serviceRoleKey) {
    const catalogUrl = new URL("/rest/v1/exchange_asset_observations", supabaseUrl);
    catalogUrl.searchParams.set("select", "base_symbol,coingecko_id,match_status,is_active");
    catalogUrl.searchParams.set("exchange", "eq.kifpool");
    catalogUrl.searchParams.set("match_status", "eq.matched");
    catalogUrl.searchParams.set("coingecko_id", "not.is.null");
    catalogUrl.searchParams.set("is_active", "eq.true");
    const catalog = [];
    for (let offset = 0; ; offset += 1000) {
      const response = await fetch(catalogUrl.toString(), {
        headers: {
          apikey: serviceRoleKey,
          authorization: "Bearer " + serviceRoleKey,
          "Range-Unit": "items",
          Range: offset + "-" + (offset + 999),
        },
        signal: AbortSignal.timeout(15000),
      });
      const body = await response.text();
      if (!response.ok) throw new Error("Supabase Kifpool catalog HTTP " + response.status + ": " + body.slice(0, 300));
      const page = JSON.parse(body);
      assert.ok(Array.isArray(page), "Supabase Kifpool catalog page is not an array");
      catalog.push(...page);
      if (page.length < 1000) break;
      if (offset >= 9000) throw new Error("Supabase Kifpool catalog exceeded safe pagination limit");
    }
    const unique = new Map();
    const ambiguous = new Set();
    for (const asset of catalog) {
      const symbol = String(asset?.base_symbol ?? "").trim().toUpperCase();
      const id = String(asset?.coingecko_id ?? "").trim();
      if (!symbol || !id || asset?.match_status !== "matched" || asset?.is_active !== true) continue;
      if (unique.has(symbol) && unique.get(symbol) !== id) ambiguous.add(symbol);
      else unique.set(symbol, id);
    }
    const matchedPrices = priced.filter(coin => {
      const symbol = String(coin?.symbol ?? "").trim().toUpperCase();
      return unique.has(symbol) && !ambiguous.has(symbol);
    });
    const matchedFractions = matchedPrices.map(coin => String(coin.priceSellIRT).split(".")[1] ?? "");
    const matchedNonTrailing = matchedFractions.map(value => value.replace(/0+$/, ""));
    const roundedToTen = value => {
      const [whole, fraction = ""] = String(value).split(".");
      const digits = fraction.padEnd(11, "0");
      let units = BigInt(whole) * 10000000000n + BigInt(digits.slice(0, 10) || "0");
      if (digits[10] >= "5") units += 1n;
      const roundedWhole = units / 10000000000n;
      const roundedFraction = String(units % 10000000000n).padStart(10, "0");
      return roundedWhole + "." + roundedFraction;
    };
    const roundedSamples = matchedPrices
      .filter(coin => String(coin.priceSellIRT) !== roundedToTen(coin.priceSellIRT))
      .slice(0, 12)
      .map(coin => ({ symbol: coin.symbol, raw: String(coin.priceSellIRT), numeric_30_10: roundedToTen(coin.priceSellIRT) }));
    console.log(
      "Kifpool matched-catalog precision audit: " +
      JSON.stringify({
        active_unique_matched_catalog_rows: unique.size - ambiguous.size,
        ambiguous_symbols: ambiguous.size,
        matched_prices: matchedPrices.length,
        raw_over_10: matchedFractions.filter(value => value.length > 10).length,
        nontrailing_fraction_over_10: matchedNonTrailing.filter(value => value.length > 10).length,
        max_fractional_digits: Math.max(0, ...matchedFractions.map(value => value.length)),
        changed_by_numeric_30_10_rounding: matchedPrices.filter(coin => String(coin.priceSellIRT) !== roundedToTen(coin.priceSellIRT)).length,
        samples: roundedSamples,
      })
    );
  } else {
    console.log("Kifpool matched-catalog precision audit SKIPPED: SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is not configured.");
  }
  console.log(`Kifpool GraphQL payload observed (tradability BLOCKED: ${kifpoolScales.filter(scale => scale > 10).length} prices exceed 10 fractional digits; exact tick-size and active matched-catalog checks remain unverified): ${coins.length} coins; ${priced.length} with priceSellIRT`);

  
  // Bounded, unauthenticated Bitpin REST probes across up to five IRT markets.
  // Read-only; at most five order-book requests per origin (well below 60/min).
  // Synthetic catalog IDs are used only to exercise the parser; canonical
  // Production catalog mapping and provider-wide approval remain separate gates.
  const bitpinOrigins = [
    "https://api.bitpin.org",
    "https://api.bitpin.ir",
    "https://api.bitpin.market",
  ];
  const bitpinFailures = [];
  let bitpinPassed = false;
  for (const bitpinBase of bitpinOrigins) {
    try {
      const bitpinMarkets = await request(bitpinBase + "/api/v1/mkt/markets/", {}, "Bitpin public market catalog");
      const bitpinTickers = await request(bitpinBase + "/api/v1/mkt/tickers/", {}, "Bitpin public tickers");
      assert.ok(Array.isArray(bitpinMarkets), "Bitpin public market catalog is not an array");
      assert.ok(Array.isArray(bitpinTickers), "Bitpin public tickers are not an array");
      const irtRows = bitpinMarkets.filter(market =>
        /^[A-Z0-9]{2,20}_IRT$/.test(String(market?.symbol ?? "").toUpperCase())
      );
      const fieldPresent = (market, key) => Object.prototype.hasOwnProperty.call(market ?? {}, key);
      console.log("Bitpin public raw IRT market schema (field-presence counts only; no values): " +
        JSON.stringify({
          irt_rows: irtRows.length,
          base_present: irtRows.filter(m => fieldPresent(m, "base")).length,
          quote_present: irtRows.filter(m => fieldPresent(m, "quote")).length,
          tradable_present: irtRows.filter(m => fieldPresent(m, "tradable")).length,
          tradable_true: irtRows.filter(m => m?.tradable === true).length,
          suspended_present: irtRows.filter(m => fieldPresent(m, "suspended")).length,
          suspended_false: irtRows.filter(m => m?.suspended === false).length,
          price_precision_present: irtRows.filter(m => fieldPresent(m, "price_precision")).length,
          base_amount_precision_present: irtRows.filter(m => fieldPresent(m, "base_amount_precision")).length,
          active_present: irtRows.filter(m => fieldPresent(m, "active")).length,
          precision_present: irtRows.filter(m => fieldPresent(m, "precision")).length,
        }));
      const counts = new Map();
      for (const market of bitpinMarkets) {
        const symbol = String(market?.symbol ?? "").toUpperCase();
        if (/^[A-Z0-9]{2,20}_IRT$/.test(symbol)) counts.set(symbol, (counts.get(symbol) ?? 0) + 1);
      }
      const tickerCounts = new Map();
      for (const ticker of bitpinTickers) {
        const symbol = String(ticker?.symbol ?? "").toUpperCase();
        if (symbol) tickerCounts.set(symbol, (tickerCounts.get(symbol) ?? 0) + 1);
      }
      const now = Date.now();
      const candidates = bitpinMarkets.filter(market => {
        const symbol = String(market?.symbol ?? "").toUpperCase();
        const match = /^([A-Z0-9]{2,20})_IRT$/.exec(symbol);
        if (!match || counts.get(symbol) !== 1 || market?.base !== match[1] || market?.quote !== "IRT"
            || market?.tradable !== true || market?.suspended !== false
            || !Number.isInteger(market?.price_precision) || market.price_precision < 0 || market.price_precision > 18
            || !Number.isInteger(market?.base_amount_precision) || market.base_amount_precision < 0
            || tickerCounts.get(symbol) !== 1) return false;
        const ticker = bitpinTickers.find(item => String(item?.symbol ?? "").toUpperCase() === symbol);
        const timestamp = Number(ticker?.timestamp);
        return Number.isFinite(timestamp) && timestamp > 0
          && timestamp * 1000 <= now + 30000 && now - timestamp * 1000 <= 120000;
      }).sort((a, b) => {
        if (a.symbol === "BTC_IRT") return -1;
        if (b.symbol === "BTC_IRT") return 1;
        return String(a.symbol).localeCompare(String(b.symbol));
      }).slice(0, 5);
      assert.ok(candidates.length > 0, "Bitpin has no unique active/fresh IRT candidates for bounded probe");
      const passedSymbols = [];
      const failedSymbols = [];
      for (const market of candidates) {
        const symbol = String(market.symbol).toUpperCase();
        try {
          const book = await request(
            bitpinBase + "/api/v1/mth/orderbook/" + encodeURIComponent(symbol) + "/",
            {}, "Bitpin public " + symbol + " order book"
          );
          const base = String(market.base).toUpperCase();
          const rows = parseBitpinTomanMarkets(
            { status: 200, body: bitpinMarkets },
            { status: 200, body: bitpinTickers },
            { [symbol]: { status: 200, body: book } },
            [{ base_symbol: base, coingecko_id: "probe-" + base.toLowerCase(), match_status: "matched", is_active: true }],
            new Date(Date.now()).toISOString(),
            Date.now()
          );
          assert.equal(rows.length, 1, "Bitpin " + symbol + " did not produce exactly one validated parser row");
          passedSymbols.push(symbol);
        } catch (error) {
          failedSymbols.push(symbol + ": " + String(error?.message ?? error).slice(0, 180));
        }
      }
      console.log("Bitpin bounded multi-market probe (" + bitpinBase + "): " +
        JSON.stringify({ passed: passedSymbols, blocked: failedSymbols, sampled: candidates.map(m => m.symbol),
          canonicalProductionCatalogMapping: "NOT_CHECKED", providerRuntime: "DISABLED" }));
      if (passedSymbols.length >= 3) {
        console.log("Bitpin multi-market public REST probe PASS: " + passedSymbols.length +
          " distinct IRT order books validated; no activation.");
        bitpinPassed = true;
        break;
      }
      throw new Error("Only " + passedSymbols.length + " of " + candidates.length +
        " sampled IRT markets passed; at least 3 are required for multi-market confirmation");
    } catch (error) {
      const reason = String(error?.message ?? error).slice(0, 300);
      bitpinFailures.push(bitpinBase + ": " + reason);
      console.log("Bitpin public REST origin probe BLOCKED (" + bitpinBase + "; no activation): " + reason);
    }
  }
  if (!bitpinPassed) {
    console.log("Bitpin multi-market public REST probe BLOCKED on documented REST origins; no activation. " +
      bitpinFailures.join(" | ").slice(0, 900));
  }
})().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
