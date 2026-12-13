import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { buildVenueExecutionPlan, buildOfflineVenueFillEvidence } from "../scripts/venue-order-intent.mjs";

const intent = {
  intentId: "intent-0001", idempotencyKey: "client-order-0001",
  canonicalPairId: "asset-btc:asset-usdt", baseAssetId: "asset-btc",
  quoteAssetId: "asset-usdt", side: "buy", orderType: "market", quantity: "1.000",
};
const candidate = {
  provider: "Gate.io", venue_symbol: "BTC_USDT", preflight_pass: true,
  execution_gate_pass: true, active_market: true, identity_valid: true,
  fresh: true, sufficient_depth: true, event_timestamp: "2026-12-07T10:00:00.000Z", spread_bps: "4.9975", slippage_bps: "0",
};
const snapshot = {
  provider: "Gate.io", symbol: "BTC_USDT", active: true,
  eventTimestamp: "2026-12-07T10:00:00.000Z",
  rules: { known: true, quantityStep: "0.001", priceStep: "0.01" },
  book: { provider: "Gate.io", symbol: "BTC_USDT", bids: [["99900", "2"]], asks: [["100000", "2"]] },
};
const gate = {
  pass: true, provider: "Gate.io", symbol: "BTC_USDT", eventTimestamp: "2026-12-07T10:00:00.000Z", side: "buy",
  quantity: "1.000", bestExecutablePrice: "100000", quoteFunds: "100000",
  spreadBps: 4.9975, slippageBps: 0,
  quoteFeeAsset: "quote", quoteFeeBps: "10",
  quoteFeeAmount: "100", netQuoteAmount: "100100",
};
const input = (overrides = {}) => ({
  intent, selectedCandidate: candidate, snapshot, gateResult: gate,
  policyId: "offline-fixture-policy-v1", freshnessPolicy: { now: Date.parse("2026-12-07T10:00:01.000Z"), maxAgeMs: 60_000 }, ...overrides,
});

test("creates a review-only immutable plan from matching qualified evidence", () => {
  const result = buildVenueExecutionPlan(input());
  assert.equal(result.status, "ready_for_review");
  assert.equal(result.dispatchable, false);
  assert.equal(result.submissionEnabled, false);
  assert.equal(result.plan.planStatus, "review_only");
  assert.equal(result.plan.executionGate.passed, true);
  assert.equal(Object.isFrozen(result.plan), true);
  assert.equal(Object.isFrozen(result.plan.marketSnapshot.book.asks), true);
  assert.throws(() => { result.plan.intent.quantity = "99"; }, TypeError);
});
test("blocks without explicit policy identity or idempotency identity", () => {
  assert.equal(buildVenueExecutionPlan(input({ policyId: "" })).reason, "policy_id_required");
  assert.equal(buildVenueExecutionPlan(input({ intent: { ...intent, idempotencyKey: "" } })).reason, "intent_or_idempotency_identity_missing");
});
test("blocks invalid canonical pair identity, unsupported order types and non-positive quantities", () => {
  assert.equal(buildVenueExecutionPlan(input({ intent: { ...intent, baseAssetId: "asset-usdt" } })).reason, "canonical_pair_identity_invalid");
  assert.equal(buildVenueExecutionPlan(input({ intent: { ...intent, orderType: "limit" } })).reason, "unsupported_order_type");
  assert.equal(buildVenueExecutionPlan(input({ intent: { ...intent, quantity: "0" } })).reason, "intent_quantity_must_be_positive");
  assert.equal(buildVenueExecutionPlan(input({ intent: { ...intent, quantity: "1e-8" } })).reason, "invalid_intent_quantity");
});
test("blocks unqualified candidates, snapshot identity mismatch and inactive market", () => {
  assert.equal(buildVenueExecutionPlan(input({ selectedCandidate: { ...candidate, fresh: false } })).reason, "venue_candidate_not_fully_qualified");
  assert.equal(buildVenueExecutionPlan(input({ snapshot: { ...snapshot, symbol: "BTC-USDT" } })).reason, "snapshot_venue_identity_or_status_mismatch");
  assert.equal(buildVenueExecutionPlan(input({ snapshot: { ...snapshot, active: false } })).reason, "snapshot_venue_identity_or_status_mismatch");
});
test("blocks failed or mismatched size-specific execution gates", () => {
  assert.equal(buildVenueExecutionPlan(input({ gateResult: { ...gate, pass: false } })).reason, "size_specific_execution_gate_not_passed");
  assert.equal(buildVenueExecutionPlan(input({ gateResult: { ...gate, quantity: "2" } })).reason, "execution_gate_intent_or_venue_mismatch");
  assert.equal(buildVenueExecutionPlan(input({ gateResult: { ...gate, provider: "KuCoin" } })).reason, "execution_gate_intent_or_venue_mismatch");
});
test("blocks missing or unsupported quote-fee evidence", () => {
  assert.equal(buildVenueExecutionPlan(input({ gateResult: { ...gate, quoteFeeAsset: "base" } })).reason, "quote_fee_evidence_missing_or_unsupported");
  assert.equal(buildVenueExecutionPlan(input({ gateResult: { ...gate, quoteFeeAmount: undefined } })).reason, "quote_fee_evidence_missing_or_unsupported");
});
test("blocks malformed snapshot timestamps and non-decimal gate metrics", () => {
  assert.equal(buildVenueExecutionPlan(input({ snapshot: { ...snapshot, eventTimestamp: "invalid" } })).reason, "snapshot_timestamp_invalid");
  assert.equal(buildVenueExecutionPlan(input({ gateResult: { ...gate, quoteFunds: "NaN" } })).reason, "quote_funds_invalid");
});
test("copies evidence before freezing and does not freeze caller-owned objects", () => {
  const result = buildVenueExecutionPlan(input());
  assert.equal(Object.isFrozen(snapshot), false);
  assert.equal(Object.isFrozen(candidate), false);
  assert.notEqual(result.plan.marketSnapshot, snapshot);
  assert.notEqual(result.plan.selectedCandidate, candidate);
});
test("blocks missing evidence instead of constructing a partial plan", () => {
  assert.equal(buildVenueExecutionPlan({}).reason, "missing_or_invalid_inputs");
});

test("blocks incomplete rules or one-sided book evidence", () => {
  assert.equal(buildVenueExecutionPlan(input({ snapshot: { ...snapshot, rules: { known: false } } })).reason, "snapshot_rules_or_depth_incomplete");
  assert.equal(buildVenueExecutionPlan(input({ snapshot: { ...snapshot, book: { ...snapshot.book, asks: [] } } })).reason, "snapshot_rules_or_depth_incomplete");
});


test("records a reproducible SHA-256 fingerprint and explicit freshness evidence for the exact snapshot", () => {
  const result = buildVenueExecutionPlan(input());
  const expected = createHash("sha256")
    .update(JSON.stringify(snapshot), "utf8")
    .digest("hex");
  assert.equal(result.status, "ready_for_review");
  assert.equal(result.plan.snapshotEvidence.hashAlgorithm, "sha256");
  assert.equal(result.plan.snapshotEvidence.snapshotPayloadHash, expected);
  assert.equal(result.plan.snapshotEvidence.providerEventTimestamp, snapshot.eventTimestamp);
  assert.equal(result.plan.snapshotEvidence.observedAt, "2026-12-07T10:00:01.000Z");
  assert.equal(result.plan.snapshotEvidence.maxAgeMs, 60_000);
  assert.equal(Object.isFrozen(result.plan.snapshotEvidence), true);
});


const simulatedFill = () => ({
  status: "filled", provider: "Gate.io", venue_symbol: "BTC_USDT", side: "buy",
  provider_timestamp: snapshot.eventTimestamp, order_book_id: 12345, snapshot_hash: "provider-book-hash",
  requested_base_quantity: "1.000", filled_base_quantity: "1.000",
  remaining_base_quantity: "0", quote_quantity: "100000",
  fee_quote: "100", fills: [{ price: "100000", base_quantity: "1.000", quote_quantity: "100000" }]
});

test("binds reconciled simulated fills to the immutable review plan with per-fill provenance", () => {
  const plan = buildVenueExecutionPlan(input()).plan;
  const result = buildOfflineVenueFillEvidence({ plan, executionResult: simulatedFill() });
  assert.equal(result.status, "ready_for_offline_audit");
  assert.equal(result.dispatchable, false);
  assert.equal(result.submissionEnabled, false);
  assert.equal(result.evidence.snapshot.snapshotPayloadHash, plan.snapshotEvidence.snapshotPayloadHash);
  assert.equal(result.evidence.snapshot.providerSnapshotId, 12345);
  assert.equal(result.evidence.execution.fills.length, 1);
  assert.equal(result.evidence.execution.quoteQuantity, "100000");
  assert.match(result.evidence.evidenceHash, /^[a-f0-9]{64}$/);
  assert.equal(Object.isFrozen(result.evidence.execution.fills[0]), true);
});

test("rejects simulated fills whose venue, timestamp, or requested size differs from the plan", () => {
  const plan = buildVenueExecutionPlan(input()).plan;
  assert.equal(buildOfflineVenueFillEvidence({ plan, executionResult: { ...simulatedFill(), provider: "KuCoin" } }).reason,
    "execution_result_does_not_match_review_plan");
  assert.equal(buildOfflineVenueFillEvidence({ plan, executionResult: { ...simulatedFill(), provider_timestamp: "2026-12-07T09:59:00.000Z" } }).reason,
    "execution_result_does_not_match_review_plan");
  assert.equal(buildOfflineVenueFillEvidence({ plan, executionResult: { ...simulatedFill(), requested_base_quantity: "2" } }).reason,
    "execution_result_does_not_match_review_plan");
});

test("rejects fill-level arithmetic and aggregate reconciliation mismatches", () => {
  const plan = buildVenueExecutionPlan(input()).plan;
  assert.equal(buildOfflineVenueFillEvidence({ plan, executionResult: {
    ...simulatedFill(), fills: [{ price: "100000", base_quantity: "1", quote_quantity: "99999" }]
  } }).reason, "fill_level_arithmetic_invalid");
  assert.equal(buildOfflineVenueFillEvidence({ plan, executionResult: {
    ...simulatedFill(), quote_quantity: "99999"
  } }).reason, "fill_totals_do_not_reconcile");
});

test("never binds fills to a dispatchable or non-review plan", () => {
  const plan = buildVenueExecutionPlan(input()).plan;
  assert.equal(buildOfflineVenueFillEvidence({ plan: { ...plan, dispatchable: true }, executionResult: simulatedFill() }).reason,
    "review_only_plan_and_execution_result_required");
});


test("requires snapshot identity and reconciles requested, filled, and remaining base amounts", () => {
  const plan = buildVenueExecutionPlan(input()).plan;
  assert.equal(buildOfflineVenueFillEvidence({
    plan, executionResult: { ...simulatedFill(), order_book_id: null, snapshot_hash: null }
  }).reason, "execution_result_does_not_match_review_plan");
  assert.equal(buildOfflineVenueFillEvidence({
    plan, executionResult: { ...simulatedFill(), remaining_base_quantity: "0.1" }
  }).reason, "fill_totals_do_not_reconcile");
  assert.equal(buildOfflineVenueFillEvidence({
    plan, executionResult: { ...simulatedFill(), status: "partial", remaining_base_quantity: "0" }
  }).reason, "fill_totals_do_not_reconcile");
});

test("attaches the same source snapshot identity and event time to each fill", () => {
  const plan = buildVenueExecutionPlan(input()).plan;
  const result = buildOfflineVenueFillEvidence({ plan, executionResult: simulatedFill() });
  const fill = result.evidence.execution.fills[0];
  assert.equal(fill.fillIndex, 0);
  assert.equal(fill.providerEventTimestamp, snapshot.eventTimestamp);
  assert.equal(fill.providerSnapshotId, 12345);
  assert.equal(fill.providerSnapshotHash, "provider-book-hash");
});


test("rejects simulated fee totals that differ from the reviewed quote-fee policy", () => {
  const plan = buildVenueExecutionPlan(input()).plan;
  assert.equal(buildOfflineVenueFillEvidence({
    plan, executionResult: { ...simulatedFill(), fee_quote: "99" }
  }).reason, "fill_totals_do_not_reconcile");
});


test("rejects sub-atomic quote products instead of accepting truncated fill arithmetic", () => {
  const plan = buildVenueExecutionPlan(input({
    intent: { ...intent, quantity: "0.5" },
    gateResult: { ...gate, quantity: "0.5" },
    snapshot: {
      ...snapshot,
      rules: { known: true, quantityStep: "0.5", priceStep: "0.000000000000000001" },
    },
  })).plan;
  assert.equal(buildOfflineVenueFillEvidence({ plan, executionResult: {
    ...simulatedFill(),
    requested_base_quantity: "0.5",
    filled_base_quantity: "0.5",
    quote_quantity: "0.000000000000000001",
    fee_quote: "0",
    fills: [{
      price: "0.000000000000000003",
      base_quantity: "0.5",
      quote_quantity: "0.000000000000000001",
    }],
  } }).reason, "fill_level_arithmetic_invalid");
});

test("rejects fill prices and quantities that violate the reviewed venue increments", () => {
  const plan = buildVenueExecutionPlan(input()).plan;
  assert.equal(buildOfflineVenueFillEvidence({ plan, executionResult: {
    ...simulatedFill(), fills: [{ price: "100000.001", base_quantity: "1", quote_quantity: "100000.001" }]
  } }).reason, "fill_level_rule_increment_invalid");
  assert.equal(buildOfflineVenueFillEvidence({ plan, executionResult: {
    ...simulatedFill(), fills: [{ price: "100000", base_quantity: "1.0001", quote_quantity: "100010" }],
    filled_base_quantity: "1.0001", remaining_base_quantity: "0"
  } }).reason, "fill_level_rule_increment_invalid");
});
