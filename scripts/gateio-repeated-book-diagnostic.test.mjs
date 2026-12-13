import test from "node:test";
import assert from "node:assert/strict";
import { runRepeatedGateBookDiagnostic } from "./gateio-repeated-book-diagnostic.mjs";

function report() {
  return { markets: Array.from({length: 30}, (_, i) => ({
    provider: "Gate.io", venue_symbol: `T${i}_USDT`,
    checks: { active_market: true, positive_two_sided_orderbook: true, provider_timestamp_known_and_fresh: false },
    orderbook: { provider_timestamp: new Date(1_700_000_000_000).toISOString(), quote_age_ms: 61_000 + i * 1_000 },
  })) };
}
test("samples stale active Gate.io books evenly and records request timing across rounds", async () => {
  let calls = 0;
  let clock = 1_800_000_000_000;
  const result = await runRepeatedGateBookDiagnostic(report(), {
    sampleLimit: 4, rounds: 3, concurrency: 2, gapMs: 0,
    now: () => clock++,
    sleepImpl: async () => {},
    fetchImpl: async () => {
      calls++;
      return { ok: true, json: async () => ({
        id: calls, update: 1_800_000_000, bids: [["1","2"]], asks: [["1.1","3"]],
      }) };
    },
  });
  assert.equal(calls, 12);
  assert.equal(result.summary.sampled_markets, 4);
  assert.equal(result.summary.rounds, 3);
  assert.equal(result.summary.requests_total, 12);
  assert.equal(result.summary.request_errors, 0);
  assert.ok(result.rounds[0].results[0].request_latency_ms >= 0);
  assert.ok(result.rounds[0].results[0].provider_timestamp_age_ms >= 0);
});
test("rejects malformed report and invalid round counts", async () => {
  await assert.rejects(() => runRepeatedGateBookDiagnostic({}, {}), /preflight report/);
  await assert.rejects(() => runRepeatedGateBookDiagnostic(report(), { rounds: 1 }), /rounds/);
});
test("does not sample inactive, fresh, or other-venue rows", async () => {
  const input = { markets: [
    ...report().markets,
    { provider:"Gate.io", venue_symbol:"OFF_USDT", checks:{active_market:false,positive_two_sided_orderbook:false,provider_timestamp_known_and_fresh:false}, orderbook:null },
    { provider:"KuCoin", venue_symbol:"K_USDT", checks:{active_market:true,positive_two_sided_orderbook:true,provider_timestamp_known_and_fresh:false}, orderbook:{provider_timestamp:new Date().toISOString()} },
  ]};
  const result = await runRepeatedGateBookDiagnostic(input, {
    sampleLimit: 2, rounds: 2, gapMs: 0, now: () => 1_800_000_000_000,
    fetchImpl: async () => ({ok:true,json:async()=>({update:1_800_000_000,bids:[["1","1"]],asks:[["2","1"]]})}),
  });
  assert.equal(result.summary.stale_gate_markets_available, 30);
  assert.equal(result.summary.sampled_markets, 2);
  assert.equal(result.summary.requests_total, 4);
});
