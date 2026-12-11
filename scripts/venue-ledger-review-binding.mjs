import { createHash } from "node:crypto";

function blocked(reason) {
  return { status: "blocked", reason, dispatchable: false, submissionEnabled: false, ledgerIntent: null };
}

/**
 * Read-only binding between an immutable venue review plan and an isolated
 * ledger-order intent. It deliberately does not reserve funds, mutate a ledger,
 * call a provider, or invoke a Production RPC.
 */
export function bindVenuePlanToLedgerReview({ plan, ledgerIntent, now, maxAgeMs } = {}) {
  if (!plan || typeof plan !== "object" || !ledgerIntent || typeof ledgerIntent !== "object") {
    return blocked("plan_and_ledger_intent_required");
  }
  if (plan.planStatus !== "review_only" || plan.dispatchable !== false || plan.submissionEnabled !== false) {
    return blocked("non_review_only_plan_rejected");
  }
  if (!Number.isSafeInteger(now) || !Number.isSafeInteger(maxAgeMs) || maxAgeMs < 0) {
    return blocked("explicit_freshness_policy_required");
  }
  const intent = plan.intent;
  const venue = plan.venue;
  const evidence = plan.snapshotEvidence;
  const snapshot = plan.marketSnapshot;
  const gate = plan.executionGate;
  if (!intent || !venue || !evidence || !snapshot || !gate) return blocked("incomplete_review_plan");
  if (!intent.intentId || !intent.idempotencyKey || !intent.canonicalPairId ||
      !intent.baseAssetId || !intent.quoteAssetId || intent.baseAssetId === intent.quoteAssetId) {
    return blocked("canonical_intent_identity_invalid");
  }
  if (!venue.provider || !venue.symbol || snapshot.provider !== venue.provider ||
      snapshot.symbol !== venue.symbol || snapshot.active !== true ||
      snapshot.book?.provider !== venue.provider || snapshot.book?.symbol !== venue.symbol) {
    return blocked("venue_snapshot_identity_mismatch");
  }
  if (gate.passed !== true || gate.side !== intent.side || gate.quantity !== intent.quantity) {
    return blocked("execution_gate_intent_mismatch");
  }
  const eventMs = Date.parse(evidence.providerEventTimestamp);
  const observedMs = Date.parse(evidence.observedAt);
  if (!Number.isFinite(eventMs) || !Number.isFinite(observedMs) ||
      evidence.providerEventTimestamp !== snapshot.eventTimestamp ||
      eventMs > now || now - eventMs > maxAgeMs || observedMs > now ||
      now - observedMs > maxAgeMs) {
    return blocked("venue_snapshot_stale_future_or_timestamp_mismatch");
  }
  if (evidence.hashAlgorithm !== "sha256" ||
      typeof evidence.snapshotPayloadHash !== "string" ||
      createHash("sha256").update(JSON.stringify(snapshot), "utf8").digest("hex") !== evidence.snapshotPayloadHash) {
    return blocked("venue_snapshot_hash_mismatch");
  }
  const expected = {
    idempotencyKey: intent.idempotencyKey,
    canonicalPairId: intent.canonicalPairId,
    baseAssetId: intent.baseAssetId,
    quoteAssetId: intent.quoteAssetId,
    side: intent.side,
    baseQuantity: intent.quantity,
  };
  for (const [key, value] of Object.entries(expected)) {
    if (ledgerIntent[key] !== value) return blocked("ledger_intent_" + key + "_mismatch");
  }
  if (typeof ledgerIntent.orderId !== "string" || !ledgerIntent.orderId.trim()) {
    return blocked("ledger_order_id_required");
  }
  if (!["buy", "sell"].includes(intent.side)) return blocked("unsupported_ledger_side");
  return {
    status: "ready_for_review",
    reason: null,
    dispatchable: false,
    submissionEnabled: false,
    ledgerIntent: Object.freeze({
      orderId: ledgerIntent.orderId,
      idempotencyKey: intent.idempotencyKey,
      canonicalPairId: intent.canonicalPairId,
      baseAssetId: intent.baseAssetId,
      quoteAssetId: intent.quoteAssetId,
      side: intent.side,
      baseQuantity: intent.quantity,
      venueProvider: venue.provider,
      venueSymbol: venue.symbol,
      snapshotPayloadHash: evidence.snapshotPayloadHash,
      providerEventTimestamp: evidence.providerEventTimestamp,
      policyId: plan.policyId,
      reviewOnly: true,
      dispatchable: false,
      submissionEnabled: false,
    }),
  };
}
