import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { buildTomanPriceUpsertRequest, buildTomanRefreshStatus, dedupeTomanPriceRows, summarizeProviderResults } from "./persistence.mjs";
import { decimalStringOrNull, isSuperAdminRpcResult, parseBit24PublicMarkets, parseBitpinTomanMarkets, hasNobitexTradableOrderBook, hasWallexTradableMarket, parseKifpoolCoins, parseJsonNumericTokensAsStrings, parseKifpoolGraphQLText, rialToTomanString } from "./approved-providers.mjs";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-digiarz-scheduler-token",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json; charset=utf-8",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: cors });

const faNames: Record<string, string> = {
  BTC: "بیت‌کوین", ETH: "اتریوم", USDT: "تتر", BNB: "بایننس کوین",
  SOL: "سولانا", XRP: "ریپل", DOGE: "دوج‌کوین", ADA: "کاردانو",
  TON: "تون‌کوین", TRX: "ترون", AVAX: "آوالانچ", LINK: "چین‌لینک",
  LTC: "لایت‌کوین", SHIB: "شیبا اینو", DOT: "پولکادات", BCH: "بیت‌کوین کش",
  ETC: "اتریوم کلاسیک", UNI: "یونی‌سواپ", AAVE: "آوه", XLM: "استلار",
};

const decimalOrNull = (...values: unknown[]): string | null => {
  for (const value of values) {
    const parsed = decimalStringOrNull(value);
    if (parsed !== null) return parsed;
  }
  return null;
};

const validAsset = (value: string) => /^[A-Z0-9]{2,20}$/.test(value);

async function getJson(url: string, provider: string, extraHeaders: Record<string, string> = {}) {
  const response = await fetch(url, {
    headers: { accept: "application/json", "user-agent": "DigiArz-Toman-Market/1.0", ...extraHeaders },
    signal: AbortSignal.timeout(12000),
  });
  if (!response.ok) throw new Error(provider + " HTTP " + response.status);
  return parseJsonNumericTokensAsStrings(await response.text());
}

function makeRow(
  exchange: string,
  asset: string,
  values: {
    price: string | null; bid?: string | null; ask?: string | null;
    high?: string | null; low?: string | null; change?: string | null;
    volume?: string | null; nameFa?: string | null; nameEn?: string | null;
  },
  fetchedAt: string,
) {
  const positive = (v: string | null | undefined) => decimalStringOrNull(v, { positive: true });
  if (!validAsset(asset) || positive(values.price) === null) return null;
  return {
    exchange,
    asset_symbol: asset,
    quote_currency: "TOMAN",
    price_toman: positive(values.price),
    bid_toman: positive(values.bid),
    ask_toman: positive(values.ask),
    high_24h_toman: positive(values.high),
    low_24h_toman: positive(values.low),
    change_24h_pct: decimalStringOrNull(values.change),
    volume_24h_toman: decimalStringOrNull(values.volume, { nonNegative: true }),
    asset_name_fa: values.nameFa || faNames[asset] || asset,
    asset_name_en: values.nameEn || asset,
    fetched_at: fetchedAt,
  };
}

async function fetchNobitex(fetchedAt: string) {
  const payload = await getJson("https://apiv2.nobitex.ir/market/stats?dstCurrency=rls", "Nobitex");
  if (payload?.status !== "ok" || !payload?.stats || typeof payload.stats !== "object") {
    throw new Error("Nobitex returned an invalid market-stats response");
  }
  const orderbooks = await getJson("https://apiv2.nobitex.ir/v3/orderbook/all", "Nobitex order books");
  if (orderbooks?.status !== "ok") throw new Error("Nobitex returned an invalid public order-book response");
  const rows = [];
  for (const [market, stats] of Object.entries(payload.stats as Record<string, any>)) {
    const match = /^([A-Z0-9]{2,20})-RLS$/i.exec(market);
    if (!match || stats?.isClosed !== false) continue;
    const asset = match[1].toUpperCase();
    if (!hasNobitexTradableOrderBook(orderbooks, asset + "IRT")) continue;
    const rialToToman = (value: unknown) => rialToTomanString(value);
    const row = makeRow("nobitex", asset, {
      price: rialToToman(stats.latest),
      bid: rialToToman(stats.bestBuy),
      ask: rialToToman(stats.bestSell),
      high: rialToToman(stats.dayHigh),
      low: rialToToman(stats.dayLow),
      change: decimalOrNull(stats.dayChange),
      volume: rialToToman(stats.volumeDst),
    }, fetchedAt);
    if (row) rows.push(row);
  }
  if (!rows.length) throw new Error("Nobitex returned no RLS-quoted crypto markets");
  return rows;
}

async function fetchWallex(fetchedAt: string) {
  const payload = await getJson("https://api.wallex.ir/v1/markets", "Wallex");
  const markets = payload?.result?.symbols;
  if (payload?.success !== true || !markets || typeof markets !== "object") {
    throw new Error("Wallex returned an invalid markets response");
  }
  const rows = [];
  for (const [market, item] of Object.entries(markets as Record<string, any>)) {
    const symbol = String(item?.symbol || market).toUpperCase();
    const match = /^([A-Z0-9]{2,20})(?:TMN|IRT)$/.exec(symbol);
    const quote = String(item?.quoteAsset || (symbol.endsWith("TMN") ? "TMN" : symbol.endsWith("IRT") ? "IRT" : "")).toUpperCase();
    if (!match || !["TMN", "IRT"].includes(quote)) continue;
    const stats = item?.stats || {};
    if (!hasWallexTradableMarket(stats)) continue;
    const row = makeRow("wallex", match[1], {
      price: decimalOrNull(stats.lastPrice),
      bid: decimalOrNull(stats.bidPrice),
      ask: decimalOrNull(stats.askPrice),
      high: decimalOrNull(stats["24h_highPrice"]),
      low: decimalOrNull(stats["24h_lowPrice"]),
      change: decimalOrNull(stats["24h_ch"]),
      volume: decimalOrNull(stats["24h_quoteVolume"]),
      nameFa: item.faBaseAsset || item.faName || null,
      nameEn: item.baseAsset || null,
    }, fetchedAt);
    if (row) rows.push(row);
  }
  if (!rows.length) throw new Error("Wallex returned no TMN/IRT-quoted crypto markets");
  return rows;
}


async function fetchBitpin(fetchedAt: string, supabaseUrl: string, serviceHeaders: Record<string, string>) {
  // Public, read-only Bitpin feeds. Only canonical, uniquely matched catalog
  // identities may reach the parser; no account key or private suspension API is used.
  const catalogUrl = new URL("/rest/v1/exchange_asset_observations", supabaseUrl);
  catalogUrl.searchParams.set("select", "base_symbol,coingecko_id,match_status,is_active");
  catalogUrl.searchParams.set("exchange", "eq.bitpin");
  catalogUrl.searchParams.set("match_status", "eq.matched");
  catalogUrl.searchParams.set("coingecko_id", "not.is.null");
  catalogUrl.searchParams.set("is_active", "eq.true");
  const matchedCatalog: any[] = [];
  for (let offset = 0; ; offset += 1000) {
    const response = await fetch(catalogUrl.toString(), {
      headers: { ...serviceHeaders, Range: `${offset}-${offset + 999}`, "Range-Unit": "items" },
      signal: AbortSignal.timeout(10000),
    });
    if (!response.ok) throw new Error("Bitpin matched-asset catalog HTTP " + response.status);
    const page = await response.json();
    if (!Array.isArray(page)) throw new Error("Bitpin matched-asset catalog returned an invalid page");
    matchedCatalog.push(...page);
    if (page.length < 1000) break;
    if (offset >= 9000) throw new Error("Bitpin matched-asset catalog exceeded the safe pagination limit");
  }
  if (!matchedCatalog.length) throw new Error("Bitpin matched-asset catalog is empty; provider remains fail-closed");

  const origin = "https://api.bitpin.org";
  const [markets, tickers] = await Promise.all([
    getJson(origin + "/api/v1/mkt/markets/", "Bitpin public markets"),
    getJson(origin + "/api/v1/mkt/tickers/", "Bitpin public tickers"),
  ]);
  if (!Array.isArray(markets) || !Array.isArray(tickers)) {
    throw new Error("Bitpin public markets or tickers response is invalid");
  }

  const idsBySymbol = new Map<string, Set<string>>();
  for (const asset of matchedCatalog) {
    const symbol = String(asset?.base_symbol ?? "").trim().toUpperCase();
    const id = String(asset?.coingecko_id ?? "").trim();
    if (!symbol || !id || asset?.match_status !== "matched" || asset?.is_active !== true) continue;
    if (!idsBySymbol.has(symbol)) idsBySymbol.set(symbol, new Set());
    idsBySymbol.get(symbol)!.add(id);
  }
  const approved = new Set([...idsBySymbol].filter(([, ids]) => ids.size === 1).map(([symbol]) => symbol));
  const marketCounts = new Map<string, number>();
  for (const market of markets) {
    const symbol = String(market?.symbol ?? "").toUpperCase();
    if (/^[A-Z0-9]{2,20}_IRT$/.test(symbol)) marketCounts.set(symbol, (marketCounts.get(symbol) ?? 0) + 1);
  }
  const tickerCounts = new Map<string, number>();
  for (const ticker of tickers) {
    const symbol = String(ticker?.symbol ?? "").toUpperCase();
    if (symbol) tickerCounts.set(symbol, (tickerCounts.get(symbol) ?? 0) + 1);
  }
  const now = Date.now();
  const candidates = markets.filter(market => {
    const symbol = String(market?.symbol ?? "").toUpperCase();
    const match = /^([A-Z0-9]{2,20})_IRT$/.exec(symbol);
    if (!match || marketCounts.get(symbol) !== 1 || market?.base !== match[1] || market?.quote !== "IRT"
        || !approved.has(match[1]) || market?.tradable !== true || market?.suspended !== false
        || !Number.isInteger(market?.price_precision) || market.price_precision < 0 || market.price_precision > 18
        || !Number.isInteger(market?.base_amount_precision) || market.base_amount_precision < 0
        || tickerCounts.get(symbol) !== 1) return false;
    const ticker = tickers.find(item => String(item?.symbol ?? "").toUpperCase() === symbol);
    const timestamp = Number.parseInt(String(ticker?.timestamp ?? ""), 10);
    return Number.isSafeInteger(timestamp) && timestamp > 0
      && timestamp * 1000 <= now + 30000 && now - timestamp * 1000 <= 120000;
  }).sort((a, b) => {
    if (a.symbol === "BTC_IRT") return -1;
    if (b.symbol === "BTC_IRT") return 1;
    return String(a.symbol).localeCompare(String(b.symbol));
  }).slice(0, 5);
  if (!candidates.length) throw new Error("Bitpin has no fresh, uniquely matched active IRT markets");

  const orderbooks: Record<string, any> = {};
  for (const market of candidates) {
    const symbol = String(market.symbol).toUpperCase();
    try {
      orderbooks[symbol] = {
        status: 200,
        body: await getJson(origin + "/api/v1/mth/orderbook/" + encodeURIComponent(symbol) + "/", "Bitpin " + symbol + " order book"),
      };
    } catch {
      // A failed book blocks only that candidate; the parser still fails closed.
    }
  }
  const rows = parseBitpinTomanMarkets(
    { status: 200, body: markets },
    { status: 200, body: tickers },
    orderbooks,
    matchedCatalog,
    fetchedAt,
  );
  if (rows.length < 3) throw new Error("Bitpin requires at least three independently valid matched IRT order books; got " + rows.length);
  return rows;
}

async function fetchBit24(fetchedAt: string, supabaseUrl: string, serviceHeaders: Record<string, string>) {
  // Public, read-only Bit24 market feed; does not require an account API key.
  // Only symbols with one active, uniquely matched CoinGecko catalog identity are persisted.
  const catalogUrl = new URL("/rest/v1/exchange_asset_observations", supabaseUrl);
  catalogUrl.searchParams.set("select", "base_symbol,coingecko_id,match_status,is_active");
  catalogUrl.searchParams.set("exchange", "eq.bit24");
  catalogUrl.searchParams.set("match_status", "eq.matched");
  catalogUrl.searchParams.set("coingecko_id", "not.is.null");
  catalogUrl.searchParams.set("is_active", "eq.true");
  const catalogResponse = await fetch(catalogUrl.toString(), {
    headers: { ...serviceHeaders, Range: "0-999", "Range-Unit": "items" },
    signal: AbortSignal.timeout(10000),
  });
  if (!catalogResponse.ok) throw new Error("Bit24 matched-asset catalog HTTP " + catalogResponse.status);
  const matchedCatalog = await catalogResponse.json();
  if (!Array.isArray(matchedCatalog) || matchedCatalog.length >= 1000) {
    throw new Error("Bit24 matched-asset catalog page is invalid or exceeds the safe bound");
  }
  const endpoint = "https://pro.bit24.cash/api/v3/markets";
  const first = await getJson(endpoint + "?per_page=100&page=1", "Bit24 public markets");
  if (!Array.isArray(first?.data?.results)) {
    throw new Error("Bit24 public markets response is missing data.results");
  }
  const lastPage = Number.parseInt(String(first.data.last_page ?? ""), 10);
  const totalRows = Number.parseInt(String(first.data.total_data ?? ""), 10);
  if (!Number.isInteger(lastPage) || lastPage < 1 || lastPage > 20
      || !Number.isInteger(totalRows) || totalRows < first.data.results.length) {
    throw new Error("Bit24 public market pagination metadata is invalid");
  }
  const remainingPages = await Promise.all(
    Array.from({ length: lastPage - 1 }, async (_, index) => {
      const pageNumber = index + 2;
      const page = await getJson(endpoint + "?per_page=100&page=" + pageNumber, "Bit24 public markets");
      if (!Array.isArray(page?.data?.results)
          || Number.parseInt(String(page?.data?.current_page ?? ""), 10) !== pageNumber) {
        throw new Error("Bit24 public market page " + pageNumber + " is invalid");
      }
      return page.data.results;
    }),
  );
  const allMarkets = [...first.data.results, ...remainingPages.flat()];
  if (allMarkets.length !== totalRows) {
    throw new Error("Bit24 public pagination returned " + allMarkets.length + " of " + totalRows + " markets");
  }
  return parseBit24PublicMarkets({ data: { results: allMarkets } }, fetchedAt, matchedCatalog);
}

async function fetchKifpool(fetchedAt: string, supabaseUrl: string, serviceHeaders: Record<string, string>) {
  const catalogUrl = new URL("/rest/v1/exchange_asset_observations", supabaseUrl);
  catalogUrl.searchParams.set("select", "base_symbol,coingecko_id,match_status");
  catalogUrl.searchParams.set("exchange", "eq.kifpool");
  catalogUrl.searchParams.set("match_status", "eq.matched");
  catalogUrl.searchParams.set("coingecko_id", "not.is.null");
  catalogUrl.searchParams.set("is_active", "eq.true");
  const matchedCatalog: any[] = [];
  for (let offset = 0; ; offset += 1000) {
    const catalogResponse = await fetch(catalogUrl.toString(), {
      headers: { ...serviceHeaders, Range: `${offset}-${offset + 999}`, "Range-Unit": "items" },
      signal: AbortSignal.timeout(10000),
    });
    if (!catalogResponse.ok) throw new Error("Kifpool matched-asset catalog HTTP " + catalogResponse.status);
    const page = await catalogResponse.json();
    if (!Array.isArray(page)) throw new Error("Kifpool matched-asset catalog returned an invalid page");
    matchedCatalog.push(...page);
    if (page.length < 1000) break;
    if (offset >= 9000) throw new Error("Kifpool matched-asset catalog exceeded the safe pagination limit");
  }

  const payload = await fetch("https://kifpool.me/api/graphql", {
    method: "POST",
    headers: {
      accept: "application/json",
      "content-type": "application/json",
      origin: "https://kifpool.me",
      referer: "https://kifpool.me/markets",
      "user-agent": "DigiArz-Toman-Market/1.0",
    },
    body: JSON.stringify({
      operationName: "headerCoins",
      variables: { search: "", offset: 0, limit: 2000 },
      extensions: {
        persistedQuery: {
          version: 1,
          sha256Hash: "bb149e99c1d2da2ca162085286128da78a9bd3936198e47e28028e20961f6f3c",
        },
      },
    }),
    signal: AbortSignal.timeout(15000),
  });
  if (!payload.ok) throw new Error("Kifpool HTTP " + payload.status);
  const rawBody = await payload.text();
  return parseKifpoolCoins(parseKifpoolGraphQLText(rawBody), matchedCatalog, fetchedAt);
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ success: false, error: "Method not allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const authorization = req.headers.get("Authorization") || "";
  if (!supabaseUrl || !anonKey || !serviceKey) {
    return json({ success: false, error: "Server configuration is incomplete" }, 500);
  }

  // The dedicated Cron job sends a Vault-backed token. Validate it through
  // a service_role-only RPC; the raw token is never stored in Edge Function env
  // or GitHub. User-triggered calls retain session + super-admin authorization.
  const schedulerToken = req.headers.get("x-digiarz-scheduler-token");
  const serviceHeaders = { apikey: serviceKey, Authorization: "Bearer " + serviceKey };
  let stage = "scheduler_authorization";
  let leaseToken: string | null = null;
  try {
    let schedulerAuthorized = false;
    if (schedulerToken) {
      const schedulerCheck = await fetch(supabaseUrl + "/rest/v1/rpc/is_toman_refresh_scheduler_token_valid", {
        method: "POST",
        headers: { ...serviceHeaders, "Content-Type": "application/json" },
        body: JSON.stringify({ p_token: schedulerToken }),
        signal: AbortSignal.timeout(8000),
      });
      if (!schedulerCheck.ok) throw new Error("Scheduler token validation failed closed: " + schedulerCheck.status);
      schedulerAuthorized = (await schedulerCheck.json()) === true;
    }
    if (!schedulerAuthorized && !authorization.startsWith("Bearer ")) {
      return json({ success: false, error: "Authentication required" }, 401);
    }
    if (!schedulerAuthorized) {
      stage = "session_validation";
      const userResponse = await fetch(supabaseUrl + "/auth/v1/user", {
        headers: { apikey: anonKey, Authorization: authorization },
        signal: AbortSignal.timeout(8000),
      });
      if (!userResponse.ok) return json({ success: false, error: "Valid user session required" }, 401);

      // Authentication alone is insufficient: this handler writes with service_role.
      // Reuse the database's canonical super-admin authorization check and fail closed.
      stage = "super_admin_authorization";
      const adminCheck = await fetch(supabaseUrl + "/rest/v1/rpc/is_current_user_super_admin", {
        method: "POST",
        headers: { apikey: anonKey, Authorization: authorization, "Content-Type": "application/json" },
        body: JSON.stringify({}),
        signal: AbortSignal.timeout(8000),
      });
      let adminCheckPayload: unknown = null;
      if (adminCheck.ok) {
        try { adminCheckPayload = await adminCheck.json(); } catch { adminCheckPayload = null; }
      }
      if (!isSuperAdminRpcResult(adminCheck.ok, adminCheckPayload)) {
        return json({ success: false, error: "Super administrator access required" }, 403);
      }
    }

    // A database-side singleton lease prevents concurrent Edge Function instances
    // from passing the cache check and fanning out to providers simultaneously.
    leaseToken = crypto.randomUUID();
    stage = "refresh_lease_acquire";
    const leaseResponse = await fetch(supabaseUrl + "/rest/v1/rpc/try_acquire_toman_market_refresh_lease", {
      method: "POST",
      headers: { ...serviceHeaders, "Content-Type": "application/json" },
      body: JSON.stringify({ p_lease_token: leaseToken, p_lease_seconds: 300 }),
      signal: AbortSignal.timeout(8000),
    });
    if (!leaseResponse.ok) {
      throw new Error("Refresh lease acquisition failed closed: " + leaseResponse.status);
    }
    const leaseAcquired = await leaseResponse.json();
    if (leaseAcquired !== true) {
      return json({ success: false, busy: true, error: "Market refresh is already running" }, 409);
    }
    stage = "cache_read";
    const latestResponse = await fetch(
      supabaseUrl + "/rest/v1/market_toman_prices?select=fetched_at&order=fetched_at.desc&limit=1",
      { headers: serviceHeaders, signal: AbortSignal.timeout(8000) },
    );
    if (!latestResponse.ok) throw new Error("Could not check Toman market cache");
    const latestRows = await latestResponse.json();
    const latestAt = latestRows?.[0]?.fetched_at ? new Date(latestRows[0].fetched_at).getTime() : 0;
    if (latestAt > 0 && Date.now() - latestAt < 45000) {
      return json({
        ...buildTomanRefreshStatus({ cached: true }),
        saved: 0,
        updated_at: latestRows[0].fetched_at,
        sources: { cache: { ok: true, count: 0 } },
      });
    }

    stage = "provider_fetch";
    const fetchedAt = new Date().toISOString();
    const sourceResults = await Promise.allSettled([
      fetchNobitex(fetchedAt),
      fetchWallex(fetchedAt),
      fetchBitpin(fetchedAt, supabaseUrl, serviceHeaders),
      // Bit24's public v3 feed currently proves only a last-price snapshot; it does not yet prove a fresh two-sided book or exact tick-size contract. Keep it out of persisted market prices until those gates are verified.
      Promise.reject(new Error("Bit24 provider blocked: public feed lacks verified two-sided order book and exact tick-size contract")),
      fetchKifpool(fetchedAt, supabaseUrl, serviceHeaders),
    ]);
    const sourceNames = ["nobitex", "wallex", "bitpin", "bit24", "kifpool"];
    const providerSummary = summarizeProviderResults(sourceResults, sourceNames);
    const sources: Record<string, { ok: boolean; count: number; error?: string }> = {};
    const collectedRows: any[] = [];
    sourceResults.forEach((result, index) => {
      const summary = providerSummary[index];
      const key = sourceNames[index];
      sources[key] = {
        ok: summary.ok,
        count: summary.count,
        ...(!summary.ok ? { error: summary.error_code } : {}),
      };
      if (result.status === "fulfilled") collectedRows.push(...result.value);
    });
    const { rows, duplicateCount } = dedupeTomanPriceRows(collectedRows);
    console.info(JSON.stringify({
      event: "toman_market_provider_results",
      providers: providerSummary,
      accepted_rows: rows.length,
      duplicate_rows_dropped: duplicateCount,
    }));
    if (!rows.length) {
      console.error(JSON.stringify({
        event: "toman_market_no_valid_provider_rows",
        providers: providerSummary,
      }));
      return json({ success: false, error: "هیچ منبعی قیمت معتبر تومانی برنگرداند.", sources }, 502);
    }

    stage = "current_price_upsert";
    const upsertRequest = buildTomanPriceUpsertRequest(supabaseUrl, rows);
    const writeResponse = await fetch(upsertRequest.url, {
      method: "POST",
      headers: { ...serviceHeaders, ...upsertRequest.headers },
      body: upsertRequest.body,
      signal: AbortSignal.timeout(15000),
    });
    if (!writeResponse.ok) {
      console.error(JSON.stringify({
        event: "toman_market_upsert_failed",
        http_status: writeResponse.status,
        row_count: rows.length,
      }));
      throw new Error("Toman market upsert failed: " + writeResponse.status + " " + (await writeResponse.text()).slice(0, 220));
    }

    // A non-empty provider response is not proof of a complete exchange snapshot.
    // Retain omitted rows: market_toman_performance marks old fetched_at values as stale.
    // Automatic pruning is intentionally disabled to avoid deleting valid rows after
    // a partial or truncated upstream response.

    stage = "history_write";
    let historySaved = 0;
    let historyWarning: string | null = null;
    try {
      const historyRows = rows.map(row => ({
        exchange: row.exchange,
        asset_symbol: row.asset_symbol,
        price_toman: row.price_toman,
        bid_toman: row.bid_toman,
        ask_toman: row.ask_toman,
        change_24h_pct: row.change_24h_pct,
        volume_24h_toman: row.volume_24h_toman,
        asset_name_fa: row.asset_name_fa,
        asset_name_en: row.asset_name_en,
      }));
      const historyWrite = await fetch(
        supabaseUrl + "/rest/v1/rpc/record_toman_market_price_history",
        {
          method: "POST",
          headers: { ...serviceHeaders, "Content-Type": "application/json" },
          body: JSON.stringify({ p_rows: historyRows, p_recorded_at: fetchedAt }),
          signal: AbortSignal.timeout(15000),
        },
      );
      if (!historyWrite.ok) {
        throw new Error("Atomic history RPC failed: " + historyWrite.status + " " + (await historyWrite.text()).slice(0, 180));
      }
      const historyInserted = await historyWrite.json();
      if (!Number.isSafeInteger(historyInserted) || historyInserted < 0 || historyInserted > historyRows.length) {
        throw new Error("Atomic history RPC returned an invalid inserted-row count");
      }
      historySaved = historyInserted;
    } catch (error) {
      historyWarning = String(error).slice(0, 220);
    }

    stage = "complete";
    return json({
      ...buildTomanRefreshStatus({ pricesSaved: rows.length, historySaved, historyWarning }),
      saved: rows.length,
      duplicate_rows_dropped: duplicateCount,
      updated_at: fetchedAt, sources,
      ...(historyWarning ? { history_warning: historyWarning } : {}),
      note: "Prices are read-only market references in Toman. They are not used to execute demo trades.",
    });
  } catch (error) {
    console.error(JSON.stringify({
      event: "toman_market_refresh_failed",
      stage,
      error_name: error instanceof Error ? error.name : "UnknownError",
    }));
    return json({
      ...buildTomanRefreshStatus({ priceWriteFailed: stage !== "history_write" && stage !== "complete" }),
      success: false,
      error: error instanceof Error ? error.message : String(error),
    }, 502);
  } finally {
    // Token-guarded release: an expired worker cannot release a newer worker's lease.
    if (leaseToken !== null) {
      try {
        const releaseResponse = await fetch(supabaseUrl + "/rest/v1/rpc/release_toman_market_refresh_lease", {
          method: "POST",
          headers: { apikey: serviceKey, Authorization: "Bearer " + serviceKey, "Content-Type": "application/json" },
          body: JSON.stringify({ p_lease_token: leaseToken }),
          signal: AbortSignal.timeout(8000),
        });
        if (!releaseResponse.ok) {
          console.error(JSON.stringify({ event: "toman_market_refresh_lease_release_failed", http_status: releaseResponse.status }));
        }
      } catch (releaseError) {
        console.error(JSON.stringify({ event: "toman_market_refresh_lease_release_failed", error_name: releaseError instanceof Error ? releaseError.name : "UnknownError" }));
      }
    }
  }
});
