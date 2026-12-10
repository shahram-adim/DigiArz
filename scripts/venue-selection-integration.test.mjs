import test from "node:test";
import assert from "node:assert/strict";
import { chooseVenue } from "./isolated-venue-execution-sim.mjs";
import { adaptVenuePreflightRow } from "./venue-preflight-adapter.mjs";
import { assessExecutionGate } from "./size-specific-execution-gate.mjs";
import { buildVenueExecutionPlan } from "./venue-order-intent.mjs";

const now = Date.parse("2026-12-07T10:00:30.000Z");
const policy = { maxSpreadBps: "20", maxSlippageBps: "20", quoteFeeBps: "10", quoteFeeAsset: "quote" };
const selectionPolicy = { maxSpreadBps: "20", maxSlippageBps: "20", ranking: ["spread_bps", "slippage_bps"], tieBreakers: [{ field: "provider", direction: "asc" }, { field: "venue_symbol", direction: "asc" }] };

function preflightRow(overrides = {}) {
  return {
    provider: "Gate.io",
    venue_symbol: "ABC_USDT",
    checks: { active_market: true },
    market_rules: {
      minimum_rules_known: true,
      min_base_amount: "0.1",
      min_quote_amount: "1",
      min_funds: "1",
      amount_precision: 1,
      price_precision: 2,
      base_increment: "0.1",
      price_increment: "0.01"
    },
    orderbook: {
      provider: "Gate.io",
      venue_symbol: "ABC_USDT",
      provider_timestamp: "2026-12-07T10:00:00.000Z",
      bids: [["10.00", "10"], ["9.99", "10"]],
      asks: [["10.01", "10"], ["10.02", "10"]]
    },
    ...overrides
  };
}

function runGate(adapted, side, quantity) {
  const timestampAgeMs = now - Date.parse(adapted.snapshot.eventTimestamp);
  const result = assessExecutionGate({
    side, sizeBase: quantity, active: adapted.snapshot.active,
    identityValid: true, timestampAgeMs,
    bids: adapted.snapshot.book.bids, asks: adapted.snapshot.book.asks
  }, policy);
  return {
    ...result, pass: result.status === "pass",
    provider: adapted.snapshot.provider, symbol: adapted.snapshot.symbol,
    eventTimestamp: adapted.snapshot.eventTimestamp,
    quantity, bestExecutablePrice: result.vwap, quoteFunds: result.quoteAmount
  };
}

function candidateFromGate(row, gate) {
  return {
    provider: row.provider,
    venue_symbol: row.venue_symbol,
    preflight_pass: row.checks.active_market === true,
    execution_gate_pass: gate.pass === true,
    active_market: row.checks?.active_market === true,
    identity_valid: true,
    fresh: gate.pass === true,
    sufficient_depth: gate.pass === true,
    event_timestamp: gate.eventTimestamp,
    spread_bps: gate.spreadBps,
    slippage_bps: gate.slippageBps
  };
}

test("connects adapted preflight through size-specific execution gate into venue selection", () => {
  const row = preflightRow();
  const adapted = adaptVenuePreflightRow(row);
  assert.equal(adapted.ok, true);
  const gate = runGate(adapted, "buy", "1");
  assert.equal(gate.pass, true);
  assert.equal(typeof gate.spreadBps, "string");
  assert.equal(typeof gate.slippageBps, "string");

  const selected = chooseVenue([candidateFromGate(row, gate)], selectionPolicy);
  assert.equal(selected.provider, "Gate.io");
  assert.equal(selected.execution_gate_pass, true);
});

test("does not select a venue when the size-specific gate rejects stale provider data", () => {
  const row = preflightRow({
    orderbook: {
      ...preflightRow().orderbook,
      provider_timestamp: "2026-12-07T09:58:00.000Z"
    }
  });
  const adapted = adaptVenuePreflightRow(row);
  assert.equal(adapted.ok, true);
  const gate = runGate(adapted, "buy", "1");
  assert.equal(gate.pass, false);
  assert.equal(chooseVenue([candidateFromGate(row, gate)], selectionPolicy), null);
});

test("does not select a venue when metadata preflight did not pass even if execution gate passed", () => {
  const row = preflightRow({ checks: { active_market: false } });
  const adapted = adaptVenuePreflightRow(row);
  assert.equal(adapted.ok, true);
  const gate = runGate(adapted, "buy", "1");
  assert.equal(gate.pass, false);
  assert.equal(chooseVenue([candidateFromGate(row, { ...gate, pass: true })], selectionPolicy), null);
});


test("connects the sell-side size-specific gate into venue selection", () => {
  const row = preflightRow();
  const adapted = adaptVenuePreflightRow(row);
  assert.equal(adapted.ok, true);
  const gate = runGate(adapted, "sell", "1");
  assert.equal(gate.pass, true);
  assert.equal(typeof gate.spreadBps, "string");
  assert.equal(typeof gate.slippageBps, "string");

  const selected = chooseVenue([candidateFromGate(row, gate)], selectionPolicy);
  assert.equal(selected.provider, "Gate.io");
  assert.equal(selected.execution_gate_pass, true);
});

test("rejects sell-side selection when the requested size exceeds available bid depth", () => {
  const row = preflightRow({
    orderbook: {
      ...preflightRow().orderbook,
      bids: [["10.00", "0.5"]]
    }
  });
  const adapted = adaptVenuePreflightRow(row);
  assert.equal(adapted.ok, true);
  const gate = runGate(adapted, "sell", "1");
  assert.equal(gate.pass, false);
  assert.equal(gate.reason, "insufficient-size-specific-depth");
  assert.equal(chooseVenue([candidateFromGate(row, gate)], selectionPolicy), null);
});


test("builds an immutable review-only intent after preflight, size gate, and explicit venue selection", () => {
  const row = preflightRow();
  const adapted = adaptVenuePreflightRow(row);
  assert.equal(adapted.ok, true);
  const request = { side: "buy", quantity: "1" };
  const gate = runGate(adapted, request.side, request.quantity);
  assert.equal(gate.pass, true);
  const selected = chooseVenue([candidateFromGate(row, gate)], selectionPolicy);
  assert.ok(selected);
  const result = buildVenueExecutionPlan({
    intent: {
      intentId: "offline-intent-001", idempotencyKey: "offline-client-order-001",
      canonicalPairId: "asset-base:asset-quote", baseAssetId: "asset-base",
      quoteAssetId: "asset-quote", side: "buy", orderType: "market", quantity: "1"
    },
    selectedCandidate: selected,
    snapshot: adapted.snapshot,
    gateResult: gate,
    policyId: "fixture-policy-v1",
    freshnessPolicy: { now, maxAgeMs: 60_000 }
  });
  assert.equal(result.status, "ready_for_review");
  assert.equal(result.plan.venue.provider, "Gate.io");
  assert.equal(result.plan.executionGate.quantity, "1");
  assert.equal(result.dispatchable, false);
  assert.equal(result.submissionEnabled, false);
  assert.equal(Object.isFrozen(result.plan), true);
});


test("fails closed when the review plan receives a stale provider snapshot despite a passing gate flag", () => {
  const row = preflightRow();
  const adapted = adaptVenuePreflightRow(row);
  const gate = runGate(adapted, "buy", "1");
  const selected = chooseVenue([candidateFromGate(row, gate)], selectionPolicy);
  const result = buildVenueExecutionPlan({
    intent: {
      intentId: "offline-intent-stale", idempotencyKey: "offline-stale",
      canonicalPairId: "asset-base:asset-quote", baseAssetId: "asset-base",
      quoteAssetId: "asset-quote", side: "buy", orderType: "market", quantity: "1"
    },
    selectedCandidate: selected, snapshot: {
      ...adapted.snapshot, eventTimestamp: "2026-12-07T09:58:00.000Z"
    }, gateResult: gate, policyId: "fixture-policy-v1",
    freshnessPolicy: { now, maxAgeMs: 60_000 }
  });
  assert.equal(result.status, "blocked");
  assert.equal(result.reason, "snapshot_timestamp_future_or_stale");
  assert.equal(result.dispatchable, false);
});

test("fails closed when the review plan receives a future-dated provider snapshot", () => {
  const row = preflightRow();
  const adapted = adaptVenuePreflightRow(row);
  const gate = runGate(adapted, "buy", "1");
  const selected = chooseVenue([candidateFromGate(row, gate)], selectionPolicy);
  const result = buildVenueExecutionPlan({
    intent: {
      intentId: "offline-intent-future", idempotencyKey: "offline-future",
      canonicalPairId: "asset-base:asset-quote", baseAssetId: "asset-base",
      quoteAssetId: "asset-quote", side: "buy", orderType: "market", quantity: "1"
    },
    selectedCandidate: selected, snapshot: {
      ...adapted.snapshot, eventTimestamp: "2026-12-07T10:01:00.000Z"
    }, gateResult: gate, policyId: "fixture-policy-v1",
    freshnessPolicy: { now, maxAgeMs: 60_000 }
  });
  assert.equal(result.status, "blocked");
  assert.equal(result.reason, "snapshot_timestamp_future_or_stale");
  assert.equal(result.dispatchable, false);
});

test("requires an explicit freshness policy rather than trusting a candidate freshness flag", () => {
  const row = preflightRow();
  const adapted = adaptVenuePreflightRow(row);
  const gate = runGate(adapted, "buy", "1");
  const selected = chooseVenue([candidateFromGate(row, gate)], selectionPolicy);
  const result = buildVenueExecutionPlan({
    intent: {
      intentId: "offline-intent-no-policy", idempotencyKey: "offline-no-policy",
      canonicalPairId: "asset-base:asset-quote", baseAssetId: "asset-base",
      quoteAssetId: "asset-quote", side: "buy", orderType: "market", quantity: "1"
    },
    selectedCandidate: selected, snapshot: adapted.snapshot, gateResult: gate,
    policyId: "fixture-policy-v1"
  });
  assert.equal(result.status, "blocked");
  assert.equal(result.reason, "explicit_snapshot_freshness_policy_required");
});


test("rejects a passing gate result that was computed from a different provider snapshot timestamp", () => {
  const row = preflightRow();
  const adapted = adaptVenuePreflightRow(row);
  const gate = runGate(adapted, "buy", "1");
  const selected = chooseVenue([candidateFromGate(row, gate)], selectionPolicy);
  const result = buildVenueExecutionPlan({
    intent: {
      intentId: "offline-intent-cross-snapshot", idempotencyKey: "offline-cross-snapshot",
      canonicalPairId: "asset-base:asset-quote", baseAssetId: "asset-base",
      quoteAssetId: "asset-quote", side: "buy", orderType: "market", quantity: "1"
    },
    selectedCandidate: selected,
    snapshot: { ...adapted.snapshot, eventTimestamp: "2026-12-07T10:00:10.000Z" },
    gateResult: gate, policyId: "fixture-policy-v1",
    freshnessPolicy: { now, maxAgeMs: 60_000 }
  });
  assert.equal(result.status, "blocked");
  assert.equal(result.reason, "execution_gate_intent_or_venue_mismatch");
  assert.equal(result.dispatchable, false);
});
