export function dedupeTomanPriceRows(inputRows) {
  if (!Array.isArray(inputRows)) throw new TypeError("Toman price rows must be an array");
  const unique = new Map();
  for (const row of inputRows) {
    if (!row || typeof row !== "object") throw new TypeError("Toman price row must be an object");
    const exchange = String(row.exchange ?? "").trim().toLowerCase();
    const asset = String(row.asset_symbol ?? "").trim().toUpperCase();
    const quote = String(row.quote_currency ?? "").trim().toUpperCase();
    if (!exchange || !asset || !quote) throw new TypeError("Toman price row is missing its unique key");
    const key = JSON.stringify([exchange, asset, quote]);
    if (!unique.has(key)) unique.set(key, row);
  }
  return { rows: [...unique.values()], duplicateCount: inputRows.length - unique.size };
}

export function buildTomanPriceUpsertRequest(supabaseUrl, rows) {
  if (!Array.isArray(rows) || rows.length === 0) throw new TypeError("At least one Toman price row is required for upsert");
  const url = new URL("/rest/v1/market_toman_prices", supabaseUrl);
  url.searchParams.set("on_conflict", "exchange,asset_symbol,quote_currency");
  return {
    url: url.toString(),
    headers: {
      "Content-Type": "application/json",
      Prefer: "resolution=merge-duplicates,return=minimal",
    },
    body: JSON.stringify(rows),
  };
}

export function classifyProviderError(error) {
  const name = error instanceof Error ? error.name : "";
  const message = error instanceof Error ? error.message : String(error ?? "");
  const text = `${name} ${message}`;
  const httpStatus = /\bHTTP\s+(\d{3})\b/i.exec(text);
  if (httpStatus) return `http_${httpStatus[1]}`;
  if (/timeout|timed out|aborted/i.test(text)) return "timeout";
  if (/invalid|no .* (?:markets|rows|ticker)|recognized format/i.test(message)) return "invalid_or_empty_response";
  return "provider_error";
}

export function summarizeProviderResults(results, providerNames) {
  return providerNames.map((provider, index) => {
    const result = results[index];
    if (!result) return { provider, ok: false, count: 0, error_code: "missing_result" };
    if (result.status === "fulfilled") return { provider, ok: true, count: Array.isArray(result.value) ? result.value.length : 0 };
    return { provider, ok: false, count: 0, error_code: classifyProviderError(result.reason) };
  });
}
export function buildWallexQuoteOnlyPatch(assetSymbol, observation, quoteFetchedAt) {
  const asset = String(assetSymbol ?? "").trim().toUpperCase();
  if (!/^[A-Z0-9]{2,20}$/.test(asset)) throw new TypeError("Wallex quote-only patch requires a valid asset symbol");
  if (!observation || observation.lastTradePrice !== null || observation.tradeStatus !== "no_recent_trade") {
    throw new TypeError("Wallex quote-only patch requires an explicit no-recent-trade observation");
  }
  if (!Number.isFinite(Date.parse(quoteFetchedAt))) throw new TypeError("Wallex quote-only patch requires a valid quote timestamp");
  const positive = value => Number.isFinite(value) && value > 0 ? value : null;
  return {
    exchange: "wallex",
    asset_symbol: asset,
    quote_currency: "TOMAN",
    bid_toman: positive(observation.bid),
    ask_toman: positive(observation.ask),
    quote_fetched_at: quoteFetchedAt,
    trade_status: "no_recent_trade",
  };
}

export function buildWallexQuoteOnlyUpdateRequest(supabaseUrl, assetSymbol, observation, quoteFetchedAt) {
  const patch = buildWallexQuoteOnlyPatch(assetSymbol, observation, quoteFetchedAt);
  const url = new URL("/rest/v1/market_toman_prices", supabaseUrl);
  url.searchParams.set("exchange", "eq.wallex");
  url.searchParams.set("asset_symbol", "eq." + patch.asset_symbol);
  url.searchParams.set("quote_currency", "eq.TOMAN");
  return {
    method: "PATCH",
    url: url.toString(),
    headers: {
      "Content-Type": "application/json",
      Prefer: "return=representation",
    },
    body: JSON.stringify({
      bid_toman: patch.bid_toman,
      ask_toman: patch.ask_toman,
      quote_fetched_at: patch.quote_fetched_at,
      trade_status: patch.trade_status,
    }),
  };
}

export function assertWallexQuoteOnlyPatchResult(rows) {
  if (!Array.isArray(rows)) {
    throw new TypeError("Wallex quote-only PATCH returned an invalid representation");
  }
  if (rows.length === 0) {
    throw new Error("Wallex quote-only PATCH matched no existing market row");
  }
  if (rows.length !== 1) {
    throw new Error("Wallex quote-only PATCH must update exactly one existing market row");
  }
  return rows[0];
}

export function summarizeWallexQuoteOnlyResults(results) {
  if (!Array.isArray(results)) throw new TypeError("Wallex quote-only results must be an array");
  const failures = results.filter(result => result?.status === "rejected");
  const noExistingRow = failures.filter(result =>
    String(result.reason instanceof Error ? result.reason.message : result.reason)
      .includes("matched no existing market row")
  ).length;
  return {
    requests: results.length,
    succeeded: results.length - failures.length,
    failed: failures.length,
    noExistingRow,
  };
}
