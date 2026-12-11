import test from "node:test";
import assert from "node:assert/strict";
import { buildOfflineVenueSelectionReview } from "./venue-execution-selection-review.mjs";

const policyId = "review-policy-v1";
const gatePolicy = { id: policyId, maxSpreadBps: "500", maxSlippageBps: "500", quoteFeeBps: "10", quoteFeeAsset: "quote" };
const selectorPolicy = {
  id: policyId, maxSpreadBps: "500", maxSlippageBps: "500",
  ranking: ["spread_bps", "slippage_bps"],
  tieBreakers: [{ field: "provider", direction: "asc" }, { field: "venue_symbol", direction: "asc" }]
};
const intent = {
  intentId: "intent-1", idempotencyKey: "idem-1", canonicalPairId: "pair-btc-usdt",
  baseAssetId: "btc", quoteAssetId: "usdt", side: "buy", orderType: "market", quantity: "1"
};
function venue(provider, symbol, bid, ask, extra = {}) {
  const book = { provider, symbol, bids: [[bid, "10"]], asks: [[ask, "10"]] };
  const snapshot = {
    provider, symbol, active: true, eventTimestamp: "2026-12-07T10:00:00.000Z",
    rules: { known: true, quantityStep: "0.001", priceStep: "0.01" }, book
  };
  return {
    candidate: {
      provider, venue_symbol: symbol, preflight_pass: true, active_market: true,
      identity_valid: true, fresh: true, ...extra
    },
    snapshot,
    gateInput: {
      side: "buy", sizeBase: "1", bids: book.bids, asks: book.asks,
      active: true, identityValid: true, timestampAgeMs: 1000
    }
  };
}
const run = (overrides = {}) => buildOfflineVenueSelectionReview({
  venues: [venue("gateio", "BTC_USDT", "99", "101"), venue("kucoin", "BTC-USDT", "99.5", "100.5")],
  selectorPolicy, gatePolicy, policyId, intent,
  observedAt: "2026-12-07T10:00:01.000Z", ...overrides
});

test("gates every venue independently, selects best valid market and returns review-only plan", () => {
  const r = run();
  assert.equal(r.status, "ready_for_review");
  assert.deepEqual(r.selected, { provider: "kucoin", venue_symbol: "BTC-USDT" });
  assert.equal(r.review.status, "ready_for_review");
  assert.equal(r.dispatchable, false);
  assert.equal(r.submissionEnabled, false);
});
test("blocks when execution gate rejects every venue for insufficient depth", () => {
  const thin = venue("gateio", "BTC_USDT", "99", "101");
  thin.gateInput.asks = [["101", "0.1"]];
  thin.snapshot.book.asks = thin.gateInput.asks;
  const r = run({ venues: [thin] });
  assert.equal(r.status, "blocked");
  assert.match(r.reason, /selector:/);
  assert.match(r.rejected[0].reason, /insufficient-size-specific-depth/);
});
test("blocks when selector finds no eligible preflight candidate", () => {
  const r = run({ venues: [venue("gateio", "BTC_USDT", "99", "101", { preflight_pass: false })] });
  assert.equal(r.status, "blocked");
  assert.equal(r.reason, "selector:no-eligible-candidate");
});
test("blocks missing or mismatched explicit policy identity", () => {
  assert.equal(run({ policyId: "" }).reason, "missing-selection-review-input");
  assert.equal(run({ selectorPolicy: { ...selectorPolicy, id: "other" } }).reason, "policy-identity-mismatch");
});
test("rejects mismatched venue/book identity before gate evaluation", () => {
  const bad = venue("gateio", "BTC_USDT", "99", "101");
  bad.snapshot.book.symbol = "ETH_USDT";
  const r = run({ venues: [bad] });
  assert.equal(r.status, "blocked");
  assert.match(r.rejected[0].reason, /identity-or-time/);
});
test("rejects stale timestamps and mismatched observed age", () => {
  const bad = venue("gateio", "BTC_USDT", "99", "101");
  bad.gateInput.timestampAgeMs = 61000;
  const r = run({ venues: [bad] });
  assert.equal(r.status, "blocked");
  assert.match(r.rejected[0].reason, /identity-or-time/);
});
test("uses deterministic explicit tie-breakers for equal execution metrics", () => {
  const r = run({ venues: [venue("zeta", "BTC_USDT", "99", "101"), venue("alpha", "BTC_USDT", "99", "101")] });
  assert.equal(r.status, "ready_for_review");
  assert.equal(r.selected.provider, "alpha");
});
test("blocks selector/execution limit drift and intent/book size mismatch", () => {
  assert.equal(run({ selectorPolicy: { ...selectorPolicy, maxSpreadBps: "499" } }).reason, "selector-execution-policy-limits-mismatch");
  const bad = venue("gateio", "BTC_USDT", "99", "101");
  bad.gateInput.sizeBase = "0.5";
  assert.equal(run({ venues: [bad] }).status, "blocked");
});
