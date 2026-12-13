#!/usr/bin/env node
/**
 * Read-only Kifpool candidate market preflight.
 *
 * Input: JSON array on stdin: [{ "coingecko_id": "...", "base_symbol": "BTC", "chain": "ethereum", "contract_address": "0x..." }]
 * When supplied, chain + contract_address form the canonical identity; CoinGecko ID is metadata.
 * Output: JSON report on stdout. Public venue endpoints only; no credentials,
 * database writes, pair activation, or order-engine integration.
 */
const GATE = "https://api.gateio.ws/api/v4";
const KUCOIN = "https://api.kucoin.com";
const MAX_AGE_MS = 60_000;

function symbolKey(value) {
  return String(value ?? "").trim().toUpperCase();
}
function positive(value) {
  const n = Number(value);
  return Number.isFinite(n) && n > 0 ? n : null;
}
function decimalRuleState(value) {
  if (value === null) return "none";
  if (typeof value !== "string" && typeof value !== "number") return "unknown";
  const raw = String(value).trim();
  if (!raw || !/^\+?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?$/.test(raw)) return "unknown";
  const mantissa = raw.split(/[eE]/, 1)[0].replace(/^\+/, "");
  return /[1-9]/.test(mantissa) ? "positive" : "none";
}
function positiveDecimalString(value) {
  return decimalRuleState(value) === "positive" ? String(value).trim() : null;
}
function precisionIncrement(value) {
  if (!Number.isSafeInteger(value) || value < 0 || value > 18) return null;
  return value === 0 ? "1" : "0." + "0".repeat(value - 1) + "1";
}
function knownPositiveIncrement(value) {
  return positiveDecimalString(value) !== null;
}
const OFFICIAL_IDENTITY_SOURCE_TYPES = new Set([
  "official_project_token_registry", "official_issuer_documentation",
  "official_exchange_asset_network_registry", "official_project_token_documentation",
  "official_project_contract_registry", "official_project_documentation",
  "official_project_contract_repository", "official_project_api_documentation",
  "official_project_token_page",
]);
function validUtcDate(value) {
  if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const date = new Date(value + "T00:00:00.000Z");
  return Number.isFinite(date.getTime()) && date.toISOString().slice(0, 10) === value && date.getTime() <= Date.now();
}
const OFFICIAL_IDENTITY_HOSTS = new Set([
  "docs.arbitrum.foundation", "basicattentiontoken.org", "docs.convexfinance.com",
  "docs.dodoex.io", "harvest.finance", "docs.goldfinch.finance", "stake.mask.io",
  "docs.marinade.finance", "github.com", "help.superrare.com", "docs.rocketpool.net",
  "cate.meme", "raw.githubusercontent.com", "catecoin.com",
]);
function hasOfficialIdentityEvidence(row) {
  if (!OFFICIAL_IDENTITY_SOURCE_TYPES.has(row.identity_source_type) || !validUtcDate(row.identity_verified_at)) return false;
  try {
    const url = new URL(row.identity_source_url);
    if (url.protocol !== "https:" || !OFFICIAL_IDENTITY_HOSTS.has(url.hostname.toLowerCase())) return false;
    if (url.hostname.toLowerCase() === "github.com" &&
        !/^\/(?:orbs-network\/orbs-token|jup-ag\/docs)(?:\/|$)/i.test(url.pathname)) return false;
    if (url.hostname.toLowerCase() === "raw.githubusercontent.com" &&
        !/^\/alchemix-finance\/deployments\/master\/mainnet\/AlchemixToken\.json$/i.test(url.pathname)) return false;
    return true;
  } catch { return false; }
}
function chainEvidenceTerms(chain) {
  const normalized = normalizeChain(chain);
  const terms = {
    ethereum: ["ethereum", "erc-20", "erc20", "eth mainnet"],
    bnb: ["bnb chain", "bnbchain", "binance smart chain", "bsc", "bep-20", "bep20"],
    arbitrum: ["arbitrum", "arbitrum one"],
    solana: ["solana", "solana mainnet"],
    tron: ["tron", "trc-20", "trc20"],
    polygon: ["polygon", "matic"],
    optimism: ["optimism"],
    base: ["base mainnet", "base network"],
    avalanche: ["avalanche", "avalanche c-chain"],
    bitcoin: ["bitcoin", "btc mainnet"],
    ton: ["ton", "the open network"],
    xrp: ["xrp ledger", "xrpl"],
  };
  return terms[normalized] ?? [normalized];
}
function contentHasExactContract(content, contract) {
  if (typeof content !== "string" || !contract) return false;
  return /^0x[0-9a-fA-F]+$/.test(contract)
    ? content.toLowerCase().includes(contract.toLowerCase())
    : content.includes(contract);
}
async function verifyOfficialIdentitySource(candidate, fetchImpl, timeoutMs) {
  if (!hasOfficialIdentityEvidence(candidate) || !candidate.chain || !candidate.contract_address) {
    return { verified: false, reason: "missing_or_invalid_source_metadata" };
  }
  try {
    const response = await fetchImpl(candidate.identity_source_url, {
      headers: { accept: "text/html,application/json,text/plain,*/*" },
      signal: AbortSignal.timeout(timeoutMs),
    });
    if (!response.ok) return { verified: false, reason: `source_http_${response.status}` };
    const content = await response.text();
    if (!contentHasExactContract(content, candidate.contract_address)) {
      return { verified: false, reason: "exact_contract_not_found_in_source_content" };
    }
    const normalizedContent = content.toLowerCase().replace(/[^a-z0-9-]+/g, " ");
    const chainMatch = chainEvidenceTerms(candidate.chain).some(term => {
      const escaped = term.toLowerCase().replace(/[.*+?^${}()|[\]\\]/g, "\\    const chainMatch = chainEvidenceTerms(candidate.chain).some(term =>
      normalizedContent.includes(term.toLowerCase())
    );");
      return new RegExp(`(?:^| )${escaped}(?: |$)`).test(normalizedContent);
    });
    if (!chainMatch) return { verified: false, reason: "chain_not_found_in_source_content" };
    return {
      verified: true, reason: "exact_chain_and_contract_found",
      checked_at: new Date().toISOString(),
      source_url: candidate.identity_source_url,
    };
  } catch (error) {
    return { verified: false, reason: String(error?.message ?? error) };
  }
}
function minimumRuleMetadataKnown(record, fields) {
  // Explicit null or exact decimal zero means no minimum; preserve all positive
  // provider decimals as strings so tiny values never pass through IEEE-754.
  // Missing, blank, negative, or malformed metadata remains unknown.
  return fields.every(field =>
    Object.prototype.hasOwnProperty.call(record, field) &&
    decimalRuleState(record[field]) !== "unknown"
  );
}
function unixMs(value) {
  const n = Number(value);
  if (!Number.isFinite(n) || n <= 0) return null;
  return n > 1e14 ? Math.floor(n / 1000) : n > 1e11 ? Math.floor(n) : Math.floor(n * 1000);
}
async function getJson(url, fetchImpl, timeoutMs) {
  const response = await fetchImpl(url, { headers: { accept: "application/json" }, signal: AbortSignal.timeout(timeoutMs) });
  if (!response.ok) throw new Error(`HTTP ${response.status} for ${new URL(url).pathname}`);
  return response.json();
}
async function mapLimit(items, limit, fn) {
  const out = new Array(items.length);
  let next = 0;
  const workers = Array.from({ length: Math.min(limit, items.length) }, async () => {
    while (true) {
      const i = next++;
      if (i >= items.length) return;
      try { out[i] = await fn(items[i]); }
      catch (error) { out[i] = { provider: items[i]?.provider, venue_symbol: items[i]?.venue_symbol, error: String(error?.message ?? error) }; }
    }
  });
  await Promise.all(workers);
  return out;
}
function candidateIndex(input) {
  if (!Array.isArray(input)) throw new TypeError("stdin must be a JSON array of candidate objects");
  const groups = new Map();
  const identitySymbols = new Map();
  const invalid = [];
  for (const row of input) {
    const base = symbolKey(row?.base_symbol);
    const id = String(row?.coingecko_id ?? "").trim();
    const chain = String(row?.chain ?? "").trim().toLowerCase();
    const contract_address = String(row?.contract_address ?? "").trim();
    const hasChain = Boolean(chain);
    const hasContract = Boolean(contract_address);
    if (!/^[A-Z0-9]{1,15}$/.test(base) || (!id && !hasChain) || hasChain !== hasContract ||
        (hasChain && (!/^[a-z0-9._:-]{1,64}$/.test(chain) || !/^[a-zA-Z0-9._:-]{1,160}$/.test(contract_address)))) {
      invalid.push({ base_symbol: base || null, coingecko_id: id || null, reason: "invalid_symbol_or_canonical_identity" });
      continue;
    }
    // EVM hex addresses are case-insensitive; base58 and other contract formats are not.
    const normalizedContract = /^0x[0-9a-fA-F]+$/.test(contract_address) ? contract_address.toLowerCase() : contract_address;
    const identity_key = hasChain
      ? `contract:${chain}:${normalizedContract}`
      : `coingecko:${id}`;
    if (!groups.has(base)) groups.set(base, []);
    groups.get(base).push({ identity_key, coingecko_id: id, chain: hasChain ? chain : null,
      contract_address: hasChain ? contract_address : null,
      identity_source_type: row?.identity_source_type ?? null,
      identity_source_url: row?.identity_source_url ?? null,
      identity_verified_at: row?.identity_verified_at ?? null });
    if (!identitySymbols.has(identity_key)) identitySymbols.set(identity_key, new Set());
    identitySymbols.get(identity_key).add(base);
  }
  const unique = [];
  const rejected = [...invalid];
  for (const [base_symbol, ids] of groups) {
    const distinct = [...new Map(ids.map(x => [x.identity_key, x])).values()];
    if (distinct.length !== 1) {
      rejected.push({ base_symbol, reason: "ambiguous_base_symbol", coingecko_ids: [...new Set(ids.map(x => x.coingecko_id))] });
      continue;
    }
    const candidate = distinct[0];
    const symbols = [...(identitySymbols.get(candidate.identity_key) ?? [])];
    if (symbols.length !== 1) {
      rejected.push({ base_symbol, coingecko_id: candidate.coingecko_id, reason: "ambiguous_canonical_identity_symbols", base_symbols: symbols });
      continue;
    }
    unique.push({ base_symbol, coingecko_id: candidate.coingecko_id, chain: candidate.chain,
      contract_address: candidate.contract_address, identity_source_type: ids[0].identity_source_type,
      identity_source_url: ids[0].identity_source_url, identity_verified_at: ids[0].identity_verified_at });
  }
  return { unique, rejected };
}
function quoteAssessment({ bid, ask, bids, asks, providerTime, capturedAt }) {
  const bestBid = positive(bid ?? bids?.[0]?.[0]);
  const bestAsk = positive(ask ?? asks?.[0]?.[0]);
  const bidSize = positive(bids?.[0]?.[1]);
  const askSize = positive(asks?.[0]?.[1]);
  const spreadPct = bestBid && bestAsk && bestAsk >= bestBid
    ? ((bestAsk - bestBid) / ((bestAsk + bestBid) / 2)) * 100 : null;
  const ageMs = providerTime == null ? null : capturedAt - providerTime;
  const normalizeLevels = levels => (Array.isArray(levels) ? levels : []).map(level => [
    String(level?.[0] ?? ""), String(level?.[1] ?? ""),
  ]);
  return {
    best_bid: bestBid, best_ask: bestAsk,
    top_bid_size: bidSize, top_ask_size: askSize,
    // Preserve provider-native decimal strings for a later isolated depth check.
    // Never use this report as an execution quote or persist it to the live engine.
    bids: normalizeLevels(bids), asks: normalizeLevels(asks),
    spread_pct: spreadPct,
    provider_timestamp: providerTime == null ? null : new Date(providerTime).toISOString(),
    quote_age_ms: ageMs,
    timestamp_fresh_within_60s: ageMs != null && ageMs >= 0 && ageMs <= MAX_AGE_MS,
    two_sided_depth: Boolean(bestBid && bestAsk && bidSize && askSize),
  };
}
function normalizeChain(value) {
  const raw = String(value ?? "").trim().toLowerCase().replace(/[^a-z0-9]/g, "");
  const aliases = {
    eth:"ethereum",erc20:"ethereum",ethereum:"ethereum",
    bsc:"bnb",bep20:"bnb",bnb:"bnb",
    arbitrum:"arbitrum",arbitrumone:"arbitrum",
    sol:"solana",solana:"solana",
    tron:"tron",trc20:"tron",
    polygon:"polygon",matic:"polygon",
    optimism:"optimism",base:"base",
    avax:"avalanche",avalanchec:"avalanche",
    btc:"bitcoin",bitcoin:"bitcoin",
    ton:"ton",theopennetwork:"ton",
    xrp:"xrp",xrpledger:"xrp",
  };
  return aliases[raw] ?? raw;
}
function normalizeContract(value) {
  const raw = String(value ?? "").trim();
  return /^0x[0-9a-fA-F]+$/.test(raw) ? raw.toLowerCase() : raw;
}
function venueIdentityMatches(candidate, provider, payload) {
  const chain = normalizeChain(candidate.chain);
  const contract = normalizeContract(candidate.contract_address);
  if (!chain || !contract) return false;
  const rows = provider === "Gate.io"
    ? (Array.isArray(payload?.chains) ? payload.chains : [])
    : (Array.isArray(payload?.data?.chains) ? payload.data.chains : []);
  return rows.some(row => {
    const venueChain = provider === "Gate.io" ? row?.name : (row?.chainId ?? row?.chainName);
    const venueContract = provider === "Gate.io" ? row?.addr : row?.contractAddress;
    return normalizeChain(venueChain) === chain &&
      Boolean(venueContract) && normalizeContract(venueContract) === contract;
  });
}
async function gateCurrencyIdentity(market, fetchImpl, timeoutMs) {
  return getJson(`${GATE}/spot/currencies/${encodeURIComponent(market.base_symbol)}`, fetchImpl, timeoutMs);
}
async function kucoinCurrencyIdentity(market, fetchImpl, timeoutMs) {
  const payload = await getJson(`${KUCOIN}/api/v3/currencies/${encodeURIComponent(market.base_symbol)}`, fetchImpl, timeoutMs);
  if (payload?.code !== "200000") throw new Error("KuCoin currency API returned a non-success code");
  return payload;
}
async function gateMarkets(fetchImpl, timeoutMs) {
  const [pairs, tickers] = await Promise.all([
    getJson(`${GATE}/spot/currency_pairs`, fetchImpl, timeoutMs),
    getJson(`${GATE}/spot/tickers`, fetchImpl, timeoutMs),
  ]);
  const tickerMap = new Map((Array.isArray(tickers) ? tickers : []).map(x => [symbolKey(x.currency_pair), x]));
  return (Array.isArray(pairs) ? pairs : []).map(pair => {
    const id = symbolKey(pair.id);
    const ticker = tickerMap.get(id) ?? {};
    return {
      provider: "Gate.io", venue_symbol: id,
      base_symbol: symbolKey(pair.base), quote_symbol: symbolKey(pair.quote),
      active: String(pair.trade_status ?? "").toLowerCase() === "tradable",
      min_base_amount: positiveDecimalString(pair.min_base_amount),
      min_quote_amount: positiveDecimalString(pair.min_quote_amount),
      minimum_rules_known: minimumRuleMetadataKnown(pair, ["min_base_amount", "min_quote_amount"]),
      amount_precision: pair.amount_precision ?? null,
      price_precision: pair.precision ?? null,
      quantity_step: precisionIncrement(pair.amount_precision),
      price_step: precisionIncrement(pair.precision),
      max_base_amount: positiveDecimalString(pair.max_base_amount),
      max_quote_amount: positiveDecimalString(pair.max_quote_amount),
      ticker_bid: positive(ticker.highest_bid), ticker_ask: positive(ticker.lowest_ask),
      ticker_last: positive(ticker.last),
      ticker_provider_timestamp: unixMs(ticker.timestamp ?? ticker.time),
    };
  });
}
async function kucoinMarkets(fetchImpl, timeoutMs) {
  const [symbols, tickerPayload] = await Promise.all([
    getJson(`${KUCOIN}/api/v2/symbols`, fetchImpl, timeoutMs),
    getJson(`${KUCOIN}/api/v1/market/allTickers`, fetchImpl, timeoutMs),
  ]);
  if (tickerPayload?.code !== "200000") throw new Error("KuCoin ticker API returned a non-success code");
  const tickerMap = new Map((tickerPayload?.data?.ticker ?? []).map(x => [symbolKey(x.symbol), x]));
  return (symbols?.data ?? []).map(s => {
    const id = symbolKey(s.symbol);
    const ticker = tickerMap.get(id) ?? {};
    return {
      provider: "KuCoin", venue_symbol: id,
      base_symbol: symbolKey(s.baseCurrency), quote_symbol: symbolKey(s.quoteCurrency),
      active: s.enableTrading === true,
      min_base_amount: positiveDecimalString(s.baseMinSize),
      min_quote_amount: positiveDecimalString(s.quoteMinSize),
      minimum_rules_known: minimumRuleMetadataKnown(s, ["baseMinSize", "quoteMinSize", "minFunds"]),
      base_increment: s.baseIncrement ?? null,
      quote_increment: s.quoteIncrement ?? null,
      price_increment: s.priceIncrement ?? null,
      quantity_step: positiveDecimalString(s.baseIncrement),
      price_step: positiveDecimalString(s.priceIncrement),
      max_base_amount: positiveDecimalString(s.baseMaxSize),
      max_quote_amount: positiveDecimalString(s.quoteMaxSize),
      min_funds: positiveDecimalString(s.minFunds),
      ticker_bid: positive(ticker.buy), ticker_ask: positive(ticker.sell),
      ticker_last: positive(ticker.last),
      ticker_provider_timestamp: unixMs(ticker.time),
    };
  });
}
async function gateBook(market, fetchImpl, timeoutMs) {
  const data = await getJson(`${GATE}/spot/order_book?currency_pair=${encodeURIComponent(market.venue_symbol)}&limit=20&with_id=true`, fetchImpl, timeoutMs);
  const capturedAt = Date.now();
  const providerTime = unixMs(data.update ?? data.current ?? data.timestamp);
  return { ...quoteAssessment({ bids: data.bids, asks: data.asks, providerTime, capturedAt }), order_book_id: data.id ?? null, depth_levels: Math.min(data.bids?.length ?? 0, data.asks?.length ?? 0) };
}
async function kucoinBook(market, fetchImpl, timeoutMs) {
  const payload = await getJson(`${KUCOIN}/api/v1/market/orderbook/level2_20?symbol=${encodeURIComponent(market.venue_symbol)}`, fetchImpl, timeoutMs);
  if (payload?.code !== "200000") throw new Error("KuCoin order-book API returned a non-success code");
  const data = payload.data ?? {};
  const capturedAt = Date.now();
  const providerTime = unixMs(data.time);
  return { ...quoteAssessment({ bids: data.bids, asks: data.asks, providerTime, capturedAt }), depth_levels: Math.min(data.bids?.length ?? 0, data.asks?.length ?? 0) };
}
export async function buildVenuePreflight(candidates, {
  fetchImpl = fetch, timeoutMs = 12_000, concurrency = 3, now = () => Date.now(),
} = {}) {
  const { unique, rejected } = candidateIndex(candidates);
  const sourceChecks = await mapLimit(unique, concurrency, async candidate => ({
    identity_key: candidate.chain && candidate.contract_address
      ? `contract:${candidate.chain}:${normalizeContract(candidate.contract_address)}`
      : `coingecko:${candidate.coingecko_id}`,
    ...await verifyOfficialIdentitySource(candidate, fetchImpl, timeoutMs),
  }));
  const sourceMap = new Map(sourceChecks.map(item => [item.identity_key, item]));
  const [gateResult, kucoinResult] = await Promise.allSettled([
    gateMarkets(fetchImpl, timeoutMs), kucoinMarkets(fetchImpl, timeoutMs),
  ]);
  const providerErrors = {};
  const venues = [];
  if (gateResult.status === "fulfilled") venues.push(...gateResult.value);
  else providerErrors["Gate.io"] = String(gateResult.reason?.message ?? gateResult.reason);
  if (kucoinResult.status === "fulfilled") venues.push(...kucoinResult.value);
  else providerErrors["KuCoin"] = String(kucoinResult.reason?.message ?? kucoinResult.reason);

  const venueMap = new Map();
  for (const market of venues) {
    if (market.quote_symbol !== "USDT") continue;
    if (!venueMap.has(market.base_symbol)) venueMap.set(market.base_symbol, []);
    venueMap.get(market.base_symbol).push(market);
  }
  const matched = unique.flatMap(candidate => (venueMap.get(candidate.base_symbol) ?? [])
    .map(market => ({ ...candidate, ...market })));
  const books = await mapLimit(matched.filter(x => x.active), concurrency, async market => {
    const book = market.provider === "Gate.io"
      ? await gateBook(market, fetchImpl, timeoutMs)
      : await kucoinBook(market, fetchImpl, timeoutMs);
    return { provider: market.provider, venue_symbol: market.venue_symbol, ...book };
  });
  const bookMap = new Map(books.map(x => [`${x.provider}:${x.venue_symbol}`, x]));
  const identityRows = await mapLimit(
    matched.filter(x => x.active && x.chain && x.contract_address),
    concurrency,
    async market => {
      const payload = market.provider === "Gate.io"
        ? await gateCurrencyIdentity(market, fetchImpl, timeoutMs)
        : await kucoinCurrencyIdentity(market, fetchImpl, timeoutMs);
      return {
        provider: market.provider, venue_symbol: market.venue_symbol,
        matched: venueIdentityMatches(market, market.provider, payload),
        checked_at: new Date(now()).toISOString(),
      };
    },
  );
  const identityMap = new Map(identityRows.map(x => [`${x.provider}:${x.venue_symbol}`, x]));
  const rows = matched.map(market => {
    const book = bookMap.get(`${market.provider}:${market.venue_symbol}`);
    const venueIdentity = identityMap.get(`${market.provider}:${market.venue_symbol}`);
    const sourceIdentityKey = market.chain && market.contract_address
      ? `contract:${market.chain}:${normalizeContract(market.contract_address)}`
      : `coingecko:${market.coingecko_id}`;
    const sourceEvidence = sourceMap.get(sourceIdentityKey);
    const errors = book?.error ? [book.error] : [];
    const checks = {
      active_market: market.active,
      // A ticker/CoinGecko ID is not a canonical asset identity. Require chain + contract
      // before any venue symbol match can be considered a passing tradability preflight.
      canonical_identity_complete: Boolean(market.chain && market.contract_address),
      official_identity_evidence_metadata_present: hasOfficialIdentityEvidence(market),
      // URL/type/date metadata is not proof that the linked source names this exact chain + contract.
      // Keep the gate closed until source content is independently retrieved and matched.
      official_identity_source_content_verified: sourceEvidence?.verified === true,
      // Base-symbol matching discovers candidate markets but cannot prove which chain/contract the venue lists.
      // Keep this separate hard gate closed until venue instrument identity is independently verified.
      venue_instrument_identity_verified: venueIdentity?.matched === true,
      positive_two_sided_orderbook: Boolean(book?.two_sided_depth),
      provider_timestamp_known_and_fresh: Boolean(book?.timestamp_fresh_within_60s),
      minimum_rules_known: market.minimum_rules_known === true,
      execution_increments_known: knownPositiveIncrement(market.quantity_step) && knownPositiveIncrement(market.price_step),
    };
    return {
      coingecko_id: market.coingecko_id, chain: market.chain ?? null, contract_address: market.contract_address ?? null, base_symbol: market.base_symbol,
      provider: market.provider, venue_symbol: market.venue_symbol,
      quote_symbol: market.quote_symbol, checks,
      tradability_preflight_pass: Object.values(checks).every(Boolean),
      market_rules: {
        min_base_amount: market.min_base_amount ?? null,
        min_quote_amount: market.min_quote_amount ?? null,
        min_funds: market.min_funds ?? null,
        max_base_amount: market.max_base_amount ?? null,
        max_quote_amount: market.max_quote_amount ?? null,
        quantity_step: market.quantity_step ?? null,
        price_step: market.price_step ?? null,
        minimum_rules_known: market.minimum_rules_known,
        execution_increments_known: checks.execution_increments_known,
        amount_precision: market.amount_precision ?? null,
        price_precision: market.price_precision ?? null,
        base_increment: market.base_increment ?? null,
        quote_increment: market.quote_increment ?? null,
      },
      official_identity_source_evidence: sourceEvidence ? { verified: sourceEvidence.verified, reason: sourceEvidence.reason, checked_at: sourceEvidence.checked_at ?? null, source_url: market.identity_source_url ?? null } : null,
      venue_identity_evidence: venueIdentity ? { matched: venueIdentity.matched, checked_at: venueIdentity.checked_at } : null,
      orderbook: book && !book.error ? book : null,
      errors,
    };
  });
  const counts = {
    candidates_input: candidates.length, candidates_unique_unambiguous: unique.length,
    rejected_ambiguous_or_invalid: rejected.length,
    exact_active_usdt_markets: rows.filter(x => x.checks.active_market).length,
    two_sided_books: rows.filter(x => x.checks.positive_two_sided_orderbook).length,
    timestamp_known_fresh_books: rows.filter(x => x.checks.provider_timestamp_known_and_fresh).length,
    minimum_rules_known: rows.filter(x => x.checks.minimum_rules_known).length,
    official_identity_source_content_verified: rows.filter(x => x.checks.official_identity_source_content_verified).length,
    preflight_passes: rows.filter(x => x.tradability_preflight_pass).length,
  };
  return {
    generated_at: new Date(now()).toISOString(),
    policy: "Read-only discovery only. A pass requires canonical identity fields, independently verified official source content matching the exact chain + contract, and independently verified venue-instrument-to-chain/contract mapping; URL/type/date metadata and base-ticker matches alone are insufficient. This is read-only discovery and never authorization to activate a demo pair.",
    counts, provider_errors: providerErrors, rejected, markets: rows,
  };
}
async function main() {
  const chunks = [];
  for await (const chunk of process.stdin) chunks.push(chunk);
  const input = JSON.parse(Buffer.concat(chunks).toString("utf8"));
  const report = await buildVenuePreflight(input);
  process.stdout.write(JSON.stringify(report, null, 2) + "\n");
}
if (import.meta.url === `file://${process.argv[1]}`) {
  main().catch(error => { console.error(error.message); process.exitCode = 1; });
}
