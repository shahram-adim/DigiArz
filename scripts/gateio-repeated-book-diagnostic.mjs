#!/usr/bin/env node
/**
 * Bounded, read-only repeated Gate.io order-book timestamp diagnostic.
 * Consumes the preflight JSON report and samples up to 24 stale active Gate.io
 * markets across the observed age range. It never submits orders or writes data.
 */
const GATE = "https://api.gateio.ws/api/v4";
const DEFAULT_SAMPLE = 24;
const DEFAULT_ROUNDS = 3;
const DEFAULT_CONCURRENCY = 2;
const DEFAULT_GAP_MS = 5_000;
const DEFAULT_TIMEOUT_MS = 12_000;

function unixMs(value) {
  const n = Number(value);
  if (!Number.isFinite(n) || n <= 0) return null;
  return n > 1e14 ? Math.floor(n / 1000) : n > 1e11 ? Math.floor(n) : Math.floor(n * 1000);
}
function pickEvenly(rows, limit) {
  if (rows.length <= limit) return rows;
  if (limit <= 1) return [rows[0]];
  return Array.from({ length: limit }, (_, i) => rows[Math.round(i * (rows.length - 1) / (limit - 1))]);
}
function sleep(ms) { return new Promise(resolve => setTimeout(resolve, ms)); }
async function mapLimit(items, limit, fn) {
  const out = new Array(items.length);
  let next = 0;
  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, async () => {
    while (true) {
      const i = next++;
      if (i >= items.length) return;
      try { out[i] = await fn(items[i]); }
      catch (error) { out[i] = { symbol: items[i].venue_symbol, error: String(error?.message ?? error) }; }
    }
  }));
  return out;
}
export async function runRepeatedGateBookDiagnostic(report, {
  fetchImpl = fetch, now = () => Date.now(), sleepImpl = sleep,
  sampleLimit = DEFAULT_SAMPLE, rounds = DEFAULT_ROUNDS,
  concurrency = DEFAULT_CONCURRENCY, gapMs = DEFAULT_GAP_MS,
  timeoutMs = DEFAULT_TIMEOUT_MS,
} = {}) {
  if (!Array.isArray(report?.markets)) throw new TypeError("input must be a preflight report with markets[]");
  if (!Number.isInteger(rounds) || rounds < 2 || rounds > 5) throw new RangeError("rounds must be 2..5");
  if (!Number.isInteger(sampleLimit) || sampleLimit < 1 || sampleLimit > 50) throw new RangeError("sampleLimit must be 1..50");
  const stale = report.markets.filter(row =>
    row?.provider === "Gate.io" && row?.checks?.active_market === true &&
    row?.checks?.positive_two_sided_orderbook === true &&
    row?.checks?.provider_timestamp_known_and_fresh === false &&
    row?.orderbook?.provider_timestamp
  ).sort((a, b) => (a.orderbook.quote_age_ms ?? 0) - (b.orderbook.quote_age_ms ?? 0));
  const sample = pickEvenly(stale, sampleLimit);
  const roundsOut = [];
  for (let round = 1; round <= rounds; round++) {
    const results = await mapLimit(sample, concurrency, async row => {
      const url = `${GATE}/spot/order_book?currency_pair=${encodeURIComponent(row.venue_symbol)}&limit=20&with_id=true`;
      const requestStartedAt = now();
      const response = await fetchImpl(url, {
        headers: { accept: "application/json" },
        signal: AbortSignal.timeout(timeoutMs),
      });
      const responseReceivedAt = now();
      if (!response.ok) throw new Error(`HTTP ${response.status}`);
      const body = await response.json();
      const providerTime = unixMs(body.update ?? body.current ?? body.timestamp);
      return {
        symbol: row.venue_symbol,
        order_book_id: body.id ?? null,
        request_started_at: new Date(requestStartedAt).toISOString(),
        response_received_at: new Date(responseReceivedAt).toISOString(),
        request_latency_ms: Math.max(0, responseReceivedAt - requestStartedAt),
        provider_timestamp: providerTime == null ? null : new Date(providerTime).toISOString(),
        provider_timestamp_age_ms: providerTime == null ? null : responseReceivedAt - providerTime,
        bid_levels: Array.isArray(body.bids) ? body.bids.length : 0,
        ask_levels: Array.isArray(body.asks) ? body.asks.length : 0,
      };
    });
    roundsOut.push({ round, captured_at: new Date(now()).toISOString(), results });
    if (round < rounds && gapMs > 0) await sleepImpl(gapMs);
  }
  const observations = roundsOut.flatMap(r => r.results);
  const summary = {
    stale_gate_markets_available: stale.length,
    sampled_markets: sample.length,
    rounds: roundsOut.length,
    requests_total: observations.length,
    request_errors: observations.filter(x => x.error).length,
    provider_timestamp_missing: observations.filter(x => !x.error && x.provider_timestamp_age_ms == null).length,
    fresh_observations_within_60s: observations.filter(x => !x.error && x.provider_timestamp_age_ms >= 0 && x.provider_timestamp_age_ms <= 60_000).length,
    stale_observations_over_60s: observations.filter(x => !x.error && x.provider_timestamp_age_ms > 60_000).length,
    future_timestamp_observations: observations.filter(x => !x.error && x.provider_timestamp_age_ms < 0).length,
  };
  return {
    generated_at: new Date(now()).toISOString(),
    policy: "Read-only repeated order-book timestamp diagnostic; not an execution quote or activation authorization.",
    sampling: { method: "evenly_spaced_by_initial_quote_age", sample_limit: sampleLimit, rounds, concurrency, inter_round_gap_ms: gapMs },
    summary, rounds: roundsOut,
  };
}
async function main() {
  const [inputPath, outputPath = "gateio-repeated-book-diagnostic.json"] = process.argv.slice(2);
  if (!inputPath) throw new Error("Usage: node scripts/gateio-repeated-book-diagnostic.mjs <preflight-report.json> [output.json]");
  const fs = await import("node:fs/promises");
  const report = JSON.parse(await fs.readFile(inputPath, "utf8"));
  const result = await runRepeatedGateBookDiagnostic(report);
  await fs.writeFile(outputPath, JSON.stringify(result, null, 2) + "\n");
  console.log(JSON.stringify(result.summary, null, 2));
}
if (import.meta.url === `file://${process.argv[1]}`) {
  main().catch(error => { console.error(error.message); process.exitCode = 1; });
}
