import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { assertWallexQuoteOnlyPatchResult, buildTomanPriceUpsertRequest, buildWallexQuoteOnlyUpdateRequest, dedupeTomanPriceRows, summarizeProviderResults } from "./persistence.mjs";
import { readWallexObservation } from "./wallex-observation.mjs";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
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

const numberOrNull = (...values: unknown[]): number | null => {
  for (const value of values) {
    if (value === null || value === undefined || value === "") continue;
    const parsed = Number(String(value).replace(/,/g, ""));
    if (Number.isFinite(parsed)) return parsed;
  }
  return null;
};

const validAsset = (value: string) => /^[A-Z0-9]{2,20}$/.test(value);

async function getJson(url: string, provider: string) {
  const response = await fetch(url, {
    headers: { accept: "application/json", "user-agent": "DigiArz-Toman-Market/1.0" },
    signal: AbortSignal.timeout(12000),
  });
  if (!response.ok) throw new Error(provider + " HTTP " + response.status);
  return await response.json();
}

function makeRow(
  exchange: string,
  asset: string,
  values: {
    price: number | null; bid?: number | null; ask?: number | null;
    high?: number | null; low?: number | null; change?: number | null;
    volume?: number | null; nameFa?: string | null; nameEn?: string | null;
  },
  fetchedAt: string,
) {
  if (!validAsset(asset) || !Number.isFinite(values.price) || Number(values.price) <= 0) return null;
  const positive = (v: number | null | undefined) => v !== null && v !== undefined && Number.isFinite(v) && v > 0 ? v : null;
  const nonNegative = (v: number | null | undefined) => v !== null && v !== undefined && Number.isFinite(v) && v >= 0 ? v : null;
  return {
    exchange,
    asset_symbol: asset,
    quote_currency: "TOMAN",
    price_toman: values.price,
    bid_toman: positive(values.bid),
    ask_toman: positive(values.ask),
    high_24h_toman: positive(values.high),
    low_24h_toman: positive(values.low),
    change_24h_pct: values.change !== null && values.change !== undefined && Number.isFinite(values.change) ? values.change : null,
    volume_24h_toman: nonNegative(values.volume),
    asset_name_fa: values.nameFa || faNames[asset] || asset,
    asset_name_en: values.nameEn || asset,
    fetched_at: fetchedAt,
    last_trade_at: fetchedAt,
    quote_fetched_at: fetchedAt,
    trade_status: "last_trade_available",
  };
}

async function fetchNobitex(fetchedAt: string) {
  const payload = await getJson("https://apiv2.nobitex.ir/market/stats?dstCurrency=rls", "Nobitex");
  if (payload?.status !== "ok" || !payload?.stats || typeof payload.stats !== "object") {
    throw new Error("Nobitex returned an invalid market-stats response");
  }
  const rows = [];
  for (const [market, stats] of Object.entries(payload.stats as Record<string, any>)) {
    const match = /^([A-Z0-9]{2,20})-RLS$/i.exec(market);
    if (!match) continue;
    const asset = match[1].toUpperCase();
    const rialToToman = (value: unknown) => {
      const n = numberOrNull(value);
      return n !== null && n > 0 ? n / 10 : null;
    };
    const row = makeRow("nobitex", asset, {
      price: rialToToman(stats.latest),
      bid: rialToToman(stats.bestBuy),
      ask: rialToToman(stats.bestSell),
      high: rialToToman(stats.dayHigh),
      low: rialToToman(stats.dayLow),
      change: numberOrNull(stats.dayChange),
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
  const rows: any[] = [];
  const quoteOnlyObservations: Array<{ asset: string; observation: ReturnType<typeof readWallexObservation> }> = [];
  for (const [market, item] of Object.entries(markets as Record<string, any>)) {
    const symbol = String(item?.symbol || market).toUpperCase();
    const match = /^([A-Z0-9]{2,20})(?:TMN|IRT)$/.exec(symbol);
    const quote = String(item?.quoteAsset || (symbol.endsWith("TMN") ? "TMN" : symbol.endsWith("IRT") ? "IRT" : "")).toUpperCase();
    if (!match || !["TMN", "IRT"].includes(quote)) continue;
    const stats = item?.stats || {};
    const observation = readWallexObservation(stats);
    const row = makeRow("wallex", match[1], {
      price: observation.lastTradePrice,
      bid: observation.bid,
      ask: observation.ask,
      high: numberOrNull(stats["24h_highPrice"]),
      low: numberOrNull(stats["24h_lowPrice"]),
      change: numberOrNull(stats["24h_ch"]),
      volume: numberOrNull(stats["24h_quoteVolume"]),
      nameFa: item.faBaseAsset || item.faName || null,
      nameEn: item.baseAsset || null,
    }, fetchedAt);
    if (row) rows.push(row);
    else if (validAsset(match[1]) && observation.tradeStatus === "no_recent_trade" && (observation.bid !== null || observation.ask !== null)) {
      quoteOnlyObservations.push({ asset: match[1], observation });
    }
  }
  if (!rows.length && quoteOnlyObservations.length === 0) throw new Error("Wallex returned no TMN/IRT-quoted crypto markets");
  (rows as any).quoteOnlyObservations = quoteOnlyObservations;
  return rows;
}

function bitpinTickerEntries(payload: any): Array<[string, any]> {
  const source = payload?.results ?? payload?.data ?? payload?.tickers ?? payload;
  if (Array.isArray(source)) {
    return source.map((item: any) => [String(item?.symbol || item?.market || ""), item]);
  }
  if (source && typeof source === "object") {
    return Object.entries(source).map(([key, value]) => [
      String((value as any)?.symbol || (value as any)?.market || key), value,
    ]);
  }
  return [];
}

async function fetchBitpin(fetchedAt: string) {
  const payload = await getJson("https://api.bitpin.org/api/v1/mkt/tickers/", "Bitpin");
  const rows = [];
  for (const [rawSymbol, item] of bitpinTickerEntries(payload)) {
    const symbol = rawSymbol.toUpperCase().replace(/[\/-]/g, "_");
    const match = /^([A-Z0-9]{2,20})_?(?:IRT|TMN)$/.exec(symbol);
    if (!match) continue;
    const asset = match[1];
    const row = makeRow("bitpin", asset, {
      price: numberOrNull(item?.last, item?.last_price, item?.lastPrice, item?.price),
      bid: numberOrNull(item?.bid, item?.best_bid, item?.bidPrice),
      ask: numberOrNull(item?.ask, item?.best_ask, item?.askPrice),
      high: numberOrNull(item?.high, item?.high_price, item?.highPrice),
      low: numberOrNull(item?.low, item?.low_price, item?.lowPrice),
      change: numberOrNull(item?.percentage, item?.priceChangePercent, item?.price_change_percent, item?.change_percent),
      volume: numberOrNull(item?.quoteVolume, item?.quote_volume, item?.quote_volume_24h, item?.quoteVolume24h),
      nameFa: item?.base_asset_name_fa || item?.faBaseAsset || null,
      nameEn: item?.base_asset_name || item?.baseAsset || null,
    }, fetchedAt);
    if (row) rows.push(row);
  }
  if (!rows.length) throw new Error("Bitpin returned no IRT/TMN ticker rows in the recognized format");
  return rows;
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
  if (!authorization.startsWith("Bearer ")) {
    return json({ success: false, error: "Authentication required" }, 401);
  }

  let stage = "session_validation";
  try {
    stage = "session_validation";
    const userResponse = await fetch(supabaseUrl + "/auth/v1/user", {
      headers: { apikey: anonKey, Authorization: authorization },
      signal: AbortSignal.timeout(8000),
    });
    if (!userResponse.ok) return json({ success: false, error: "Valid user session required" }, 401);

    const serviceHeaders = { apikey: serviceKey, Authorization: "Bearer " + serviceKey };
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
        success: true, saved: 0, history_saved: 0, cached: true,
        updated_at: latestRows[0].fetched_at,
        sources: { cache: { ok: true, count: 0 } },
      });
    }

    stage = "provider_fetch";
    const fetchedAt = new Date().toISOString();
    const sourceResults = await Promise.allSettled([
      fetchNobitex(fetchedAt), fetchWallex(fetchedAt), fetchBitpin(fetchedAt),
    ]);
    const sourceNames = ["nobitex", "wallex", "bitpin"];
    const providerSummary = summarizeProviderResults(sourceResults, sourceNames);
    const sources: Record<string, { ok: boolean; count: number; error?: string }> = {};
    const collectedRows: any[] = [];
    const wallexQuoteOnlyObservations: Array<{ asset: string; observation: ReturnType<typeof readWallexObservation> }> = [];
    sourceResults.forEach((result, index) => {
      const summary = providerSummary[index];
      const key = sourceNames[index];
      sources[key] = {
        ok: summary.ok,
        count: summary.count,
        ...(!summary.ok ? { error: summary.error_code } : {}),
      };
      if (result.status === "fulfilled") {
        collectedRows.push(...result.value);
        if (key === "wallex") wallexQuoteOnlyObservations.push(...((result.value as any).quoteOnlyObservations || []));
      }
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

    stage = "wallex_quote_only_updates";
    const quoteOnlyResults = await Promise.allSettled(wallexQuoteOnlyObservations.map(async ({ asset, observation }) => {
      const request = buildWallexQuoteOnlyUpdateRequest(supabaseUrl, asset, observation, fetchedAt);
      const response = await fetch(request.url, {
        method: request.method,
        headers: { ...serviceHeaders, ...request.headers },
        body: request.body,
        signal: AbortSignal.timeout(10000),
      });
      if (!response.ok) throw new Error("Wallex quote-only PATCH failed: " + response.status);
      const updatedRows = await response.json();
      assertWallexQuoteOnlyPatchResult(updatedRows);
    }));
    const quoteOnlySucceeded = quoteOnlyResults.filter(result => result.status === "fulfilled").length;
    const quoteOnlyFailures = quoteOnlyResults.filter(result => result.status === "rejected");
    const quoteOnlyFailed = quoteOnlyFailures.length;
    const quoteOnlyNoExistingRow = quoteOnlyFailures.filter(result =>
      String(result.reason instanceof Error ? result.reason.message : result.reason)
        .includes("matched no existing market row")
    ).length;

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
      success: true, saved: rows.length, duplicate_rows_dropped: duplicateCount, history_saved: historySaved,
      wallex_quote_only_requests: wallexQuoteOnlyObservations.length,
      wallex_quote_only_succeeded: quoteOnlySucceeded,
      wallex_quote_only_failed: quoteOnlyFailed,
      wallex_quote_only_no_existing_row: quoteOnlyNoExistingRow,
      ...(quoteOnlyFailed ? { wallex_quote_only_warning: quoteOnlyFailed + " quote-only updates failed; " + quoteOnlyNoExistingRow + " had no existing row" } : {}),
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
    return json({ success: false, error: error instanceof Error ? error.message : String(error) }, 502);
  }
});
