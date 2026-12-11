import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { bindVenuePlanToLedgerReview } from "./venue-ledger-review-binding.mjs";
import { createLedger, walletSnapshot } from "./isolated-reservation-ledger.mjs";

const now = Date.parse("2026-12-10T12:00:30.000Z");
const snapshot = {
  provider: "Gate.io", symbol: "BTC_USDT", active: true,
  eventTimestamp: "2026-12-10T12:00:00.000Z",
  rules: { known: true, quantityStep: "0.001", priceStep: "0.01" },
  book: { provider: "Gate.io", symbol: "BTC_USDT", bids: [["99900", "2"]], asks: [["100000", "2"]] },
};
const plan = {
  planStatus: "review_only", dispatchable: false, submissionEnabled: false,
  policyId: "test-policy-v1",
  intent: {
    intentId: "intent-1", idempotencyKey: "idem-1", canonicalPairId: "btc-usdt",
    baseAssetId: "btc", quoteAssetId: "usdt", side: "buy", quantity: "0.01",
  },
  venue: { provider: "Gate.io", symbol: "BTC_USDT" },
  marketSnapshot: snapshot,
  snapshotEvidence: {
    hashAlgorithm: "sha256",
    snapshotPayloadHash: createHash("sha256").update(JSON.stringify(snapshot)).digest("hex"),
    providerEventTimestamp: snapshot.eventTimestamp,
    observedAt: "2026-12-10T12:00:05.000Z",
    maxAgeMs: 60_000,
  },
  executionGate: { passed: true, side: "buy", quantity: "0.01" },
};
const ledgerIntent = {
  orderId: "ledger-order-1", idempotencyKey: "idem-1", canonicalPairId: "btc-usdt",
  baseAssetId: "btc", quoteAssetId: "usdt", side: "buy", baseQuantity: "0.01",
};

test("binds a fresh immutable venue review plan to a matching ledger intent without dispatch", () => {
  const ledger = createLedger({ USDT: { available: "1000" }, BTC: { available: "0" } });
  const before = walletSnapshot(ledger);
  const result = bindVenuePlanToLedgerReview({ plan, ledgerIntent, now, maxAgeMs: 60_000 });
  assert.equal(result.status, "ready_for_review");
  assert.equal(result.dispatchable, false);
  assert.equal(result.submissionEnabled, false);
  assert.equal(result.ledgerIntent.venueProvider, "Gate.io");
  assert.equal(result.ledgerIntent.snapshotPayloadHash, plan.snapshotEvidence.snapshotPayloadHash);
  assert.deepEqual(walletSnapshot(ledger), before);
  assert.equal(Object.keys(ledger.orders).length, 0);
});

test("rejects stale and future venue snapshots", () => {
  const stale = { ...plan, snapshotEvidence: { ...plan.snapshotEvidence, providerEventTimestamp: "2026-12-10T11:00:00.000Z" } };
  assert.equal(bindVenuePlanToLedgerReview({ plan: stale, ledgerIntent, now, maxAgeMs: 60_000 }).reason,
    "venue_snapshot_stale_future_or_timestamp_mismatch");
  const futureSnapshot = { ...plan, marketSnapshot: { ...snapshot, eventTimestamp: "2026-12-10T12:01:00.000Z" } };
  const future = { ...futureSnapshot, snapshotEvidence: { ...plan.snapshotEvidence, providerEventTimestamp: "2026-12-10T12:01:00.000Z" } };
  future.snapshotEvidence.snapshotPayloadHash = createHash("sha256").update(JSON.stringify(future.marketSnapshot)).digest("hex");
  assert.equal(bindVenuePlanToLedgerReview({ plan: future, ledgerIntent, now, maxAgeMs: 60_000 }).reason,
    "venue_snapshot_stale_future_or_timestamp_mismatch");
});

test("rejects changed snapshot payload and venue identity", () => {
  const changedSnapshot = { ...snapshot, book: { ...snapshot.book, asks: [["100001", "2"]] } };
  assert.equal(bindVenuePlanToLedgerReview({ plan: { ...plan, marketSnapshot: changedSnapshot }, ledgerIntent, now, maxAgeMs: 60_000 }).reason,
    "venue_snapshot_hash_mismatch");
  const wrongVenue = { ...plan, venue: { provider: "KuCoin", symbol: "BTC-USDT" } };
  assert.equal(bindVenuePlanToLedgerReview({ plan: wrongVenue, ledgerIntent, now, maxAgeMs: 60_000 }).reason,
    "venue_snapshot_identity_mismatch");
});

test("rejects mismatched idempotency, asset pair, side, or quantity", () => {
  for (const patch of [
    { idempotencyKey: "other" }, { canonicalPairId: "eth-usdt" }, { baseAssetId: "eth" }, { quoteAssetId: "usdc" },
    { side: "sell" }, { baseQuantity: "0.02" },
  ]) {
    const result = bindVenuePlanToLedgerReview({ plan, ledgerIntent: { ...ledgerIntent, ...patch }, now, maxAgeMs: 60_000 });
    assert.equal(result.status, "blocked");
    assert.match(result.reason, /^ledger_intent_/);
  }
});

test("rejects plans that are marked dispatchable or omit explicit freshness", () => {
  assert.equal(bindVenuePlanToLedgerReview({
    plan: { ...plan, dispatchable: true }, ledgerIntent, now, maxAgeMs: 60_000,
  }).reason, "non_review_only_plan_rejected");
  assert.equal(bindVenuePlanToLedgerReview({ plan, ledgerIntent, now }).reason,
    "explicit_freshness_policy_required");
});
