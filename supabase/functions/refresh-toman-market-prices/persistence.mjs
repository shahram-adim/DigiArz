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
  if (/api key not configured|configuration missing|not configured/i.test(message)) return "configuration_missing";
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

export function parseBit24TomanMarkets(payload, fetchedAt) {
  if (payload?.success !== true || !Array.isArray(payload?.data?.results)) {
    throw new Error("Bit24 returned an invalid markets response");
  }
  const rows = [];
  for (const market of payload.data.results) {
    const base = market?.base_coin;
    const quote = market?.quote_coin;
    const symbol = String(base?.symbol ?? "").trim().toUpperCase();
    if (!/^[A-Z0-9]{2,20}$/.test(symbol)) continue;
    if (Number(base?.coin_type) !== 0 || String(quote?.symbol ?? "").toUpperCase() !== "IRT") continue;
    const info = market?.market_24h_information ?? {};
    const price = Number(info.last_price ?? market.each_price);
    if (!Number.isFinite(price) || price <= 0) continue;
    rows.push({
      exchange: "bit24",
      asset_symbol: symbol,
      quote_currency: "TOMAN",
      price_toman: price,
      bid_toman: null,
      ask_toman: null,
      high_24h_toman: Number.isFinite(Number(info.max_price)) && Number(info.max_price) > 0 ? Number(info.max_price) : null,
      low_24h_toman: Number.isFinite(Number(info.min_price)) && Number(info.min_price) > 0 ? Number(info.min_price) : null,
      change_24h_pct: Number.isFinite(Number(info.change_percent)) ? Number(info.change_percent) : null,
      volume_24h_toman: Number.isFinite(Number(info.quote_volume)) && Number(info.quote_volume) >= 0 ? Number(info.quote_volume) : null,
      asset_name_fa: base.fa_name || symbol,
      asset_name_en: base.name || symbol,
      fetched_at: fetchedAt,
    });
  }
  // Empty but structurally valid pages are normal at the end of pagination.
  // The caller validates that the complete paginated result contains rows.
  return rows;
}


export function parseKifpoolTomanCoins(payload, fetchedAt, allowedAssets) {
  if (!payload || payload.errors || !Array.isArray(payload?.data?.coinList?.coins)) {
    throw new Error("Kifpool returned an invalid headerCoins response");
  }
  if (!(allowedAssets instanceof Set) || allowedAssets.size === 0) {
    throw new Error("Kifpool crypto allowlist is empty");
  }
  const rows = [];
  for (const coin of payload.data.coinList.coins) {
    const symbol = String(coin?.symbol ?? "").trim().toUpperCase();
    if (!/^[A-Z0-9]{2,20}$/.test(symbol) || !allowedAssets.has(symbol)) continue;
    const price = Number(String(coin?.priceSellIRT ?? "").replace(/,/g, ""));
    if (!Number.isFinite(price) || price <= 0) continue;
    const changeRaw = coin?.priceChangePercent;
    const change = changeRaw === null || changeRaw === undefined || changeRaw === "" ? null : Number(changeRaw);
    rows.push({
      exchange: "kifpool", asset_symbol: symbol, quote_currency: "TOMAN",
      price_toman: price, bid_toman: null, ask_toman: null,
      high_24h_toman: null, low_24h_toman: null,
      change_24h_pct: Number.isFinite(change) ? change : null,
      volume_24h_toman: null,
      asset_name_fa: typeof coin?.name === "string" ? coin.name.slice(0, 120) : symbol,
      asset_name_en: typeof coin?.title === "string" ? coin.title.slice(0, 120) : symbol,
      fetched_at: fetchedAt,
    });
  }
  return rows;
}
